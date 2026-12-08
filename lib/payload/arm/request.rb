require "payload/exceptions"
require "payload/utils"
require "payload/arm/attr"
require "net/http"
require "securerandom"
require "uri"
require "json"

module Payload
	class ARMRequest
		RETRYABLE_ERRORS = [
			Net::OpenTimeout, Net::ReadTimeout, EOFError, SocketError,
			Errno::ECONNREFUSED, Errno::ECONNRESET, Errno::EHOSTUNREACH, Errno::ETIMEDOUT,
			Payload::ServiceUnavailable, Payload::IdempotencyInProgress, Payload::UnknownResponse,
		].freeze
		RETRY_BASE_DELAY = 0.5
		RETRY_MAX_DELAY = 2.0

		@cls = nil

		def initialize(cls=nil, session=nil)
			@cls = cls
			@session = session || Payload::Session.new(Payload::api_key, Payload::api_url)
			@filters = {}
			@group_by = []
			@order_by = []
			@limit = nil
			@offset = nil
			@filter_objects = []
		end

		def select(*args, **data)
			@filters['fields'] = args.map { |a| a.strip }.join(',')
			return self
		end

		def group_by(*args, **data)
			@group_by.concat(args)
			self
		end

		def order_by(*args, **data)
			@order_by.concat(args)
			self
		end

		def limit(n)
			@limit = n
			self
		end

		def offset(n)
			@offset = n
			self
		end

		def filter_by(*args, **data)
			args.each do |f|
				@filter_objects << f if f.respond_to?(:attr) && f.respond_to?(:opval)
			end
			if !@cls.nil? && @cls.poly
				data = data.merge(@cls.poly)
			end
			@filters = @filters.merge(data)
			return self
		end

		def all()
			# TODO: I don't think this applies the @poly variable as intended?
			return self._request('Get')
		end

		def [](key)
			case key
			when Range
				raise ArgumentError, 'Negative slice indices not supported' if key.begin && key.begin < 0
				raise ArgumentError, 'Negative slice indices not supported' if key.end && key.end < 0
				offset(key.begin).limit(key.size).all()
			else
				raise TypeError, "invalid key or index: #{key.inspect}"
			end
		end

		def get(id)
			if id.nil? || id.empty?
				throw 'id cannot be empty'
			end

			return self._request('Get', id: id)
		end

		def update(**updates)
			return self.filter_by(mode: 'query')
				._request('Put', json: updates)
		end

		def update_all(updates)
			updates.map do |obj, update|
				if obj.kind_of?(ARMObject)
					if @cls and not obj.instance_of?(@cls)
						throw "All objects must be of the same type"
					end

					@cls = obj.class
				end
			end

			updates = {
				object: 'list',
				values: updates.map do |obj, update|
					update['id'] = obj.id
					update
				end
			}

			return self._request('Put', json: updates)
		end

		def delete_all(objects)
			deletes = objects.map do |obj|
				if obj.kind_of?(ARMObject)
					if @cls and not obj.instance_of?(@cls)
						throw "All objects must be of the same type"
					end

					@cls = obj.class
					obj = { id: obj.id }
				end

				obj
			end

			data = { object: 'list', values: deletes }

			return self._request('Delete', json: data)
		end

		def delete()
			return self.filter_by(mode: 'query')
				._request('Delete')
		end

		def create(data, headers = nil)
			if data.is_a? Array
				data = data.map do |obj|
					if obj.kind_of?(ARMObject)
						if @cls and not obj.instance_of?(@cls)
							throw "All objects must be of the same type"
						end

						@cls = obj.class
						obj = obj.data
					end

					if @cls.poly
						obj = obj.merge(@cls.poly)
					end

					obj
				end

				data = { object: 'list', values: data }
			else
				if data.kind_of?(ARMObject)
					@cls = data.class
					data = data.data
				end
				if @cls.poly
					data = data.merge(@cls.poly)
				end
			end

			return self._with_retries(headers) do |request_headers|
				self._request('Post', json: data, headers: request_headers)
			end
		end

		def _execute_request(http, request)
			http.request(request)
		end

		def _with_retries(headers)
			max_retries = @session.max_retries
			if max_retries <= 0
				return yield headers
			end

			if !(headers && headers['Idempotency-Key'])
				headers = (headers || {}).merge('Idempotency-Key' => SecureRandom.uuid)
			end

			attempt = 0
			begin
				return yield headers
			rescue *RETRYABLE_ERRORS => error
				if attempt >= max_retries
					if !error.is_a?(Payload::PayloadError)
						error = Payload::ConnectionError.new(error.message)
					end
					error.idempotency_key = headers['Idempotency-Key']
					raise error
				end

				attempt += 1
				delay = [RETRY_BASE_DELAY * (2 ** (attempt - 1)), RETRY_MAX_DELAY].min
				sleep(delay * (0.5 + rand / 2))
				retry
			end
		end

		def request_params
			params = @filters.dup
			@filter_objects.each { |f| params[f.attr] = f.opval }
			@group_by.each_with_index { |v, i| params["group_by[#{i}]"] = v.to_s }
			@order_by.each_with_index { |v, i| params["order_by[#{i}]"] = v.to_s }
			params['limit'] = @limit.to_s if @limit
			params['offset'] = @offset.to_s if @offset
			params
		end

		def _request(method, id: nil, json: nil, headers: nil)
			if !@cls.nil?
				if @cls.spec.key?("endpoint")
					endpoint = @cls.spec["endpoint"]
				else
					obj = @cls.spec["object"]
					endpoint = "/" + (obj.end_with?("s") ? obj : obj + "s")
				end
			else
				if json.is_a? Array
					if json.all? {|obj| obj.key?("object") }
						obj = json[0]["object"]
						endpoint = (obj.end_with?("s") ? obj : obj + "s")
					end
				end
			end

			if id
				endpoint = File.join(endpoint, id)
			end

			params = request_params
			url = URI.join(@session.api_url, endpoint)
			url.query = URI.encode_www_form(params)

			http = Net::HTTP.new(url.host, url.port)

			if url.port == 443
				http.use_ssl = true
			end

			request = Net::HTTP.const_get(method).new(url.request_uri)
			request.basic_auth(@session.api_key, '')

			if json
				request.body = json.to_json
				request.add_field('Content-Type', 'application/json')
			end

			request_headers = {}
			if @session.api_version
				request_headers['X-API-Version'] = @session.api_version
			end
			if headers
				request_headers.merge!(headers)
			end
			request_headers.each { |name, value| request.add_field(name, value) }

			response = self._execute_request(http, request)

			begin
				data = JSON.parse(response.body)
			rescue JSON::ParserError
				if response.code == '500'
					raise Payload::InternalError.new
				else
					raise Payload::UnknownResponse.new("Unexpected response from the API (HTTP #{response.code})")
				end
			end

			if response.code == '200'
				if data['object'] == 'list'
					return data['values'].map do |obj|
						cls = Payload::get_cls(obj)
						cls = @cls if cls.nil? && !@cls.nil?
						if cls.nil?
							obj
						else
							ret = cls.new(obj, @session)
							ret
						end
					end
				else
					cls = Payload::get_cls(data)
					cls = @cls if cls.nil? && !@cls.nil?
					if cls.nil?
						return data
					else
						return cls.new(data, @session)
					end
				end
			else
				for error in Payload::subclasses(Payload::PayloadError)
					if error.code != response.code or error.name.split('::')[-1] != data['error_type']
						next
					end

					raise error.new(data['error_description'], data)
				end

				raise Payload::BadRequest.new(data['error_description'], data)
			end
		end
	end
end
