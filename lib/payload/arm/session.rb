require 'payload/arm/request'
require 'payload/arm/attr'

module Payload
    class Session
        attr_accessor :api_key, :api_url, :api_version
        attr_reader :max_retries
        
        def initialize(api_key = nil, api_url = nil, api_version = nil, **kwargs)
            @api_key = kwargs[:api_key] || api_key
            @api_url = kwargs[:api_url] || api_url || Payload.URL
            @api_version = kwargs[:api_version] || api_version || Payload.api_version
            @max_retries = kwargs[:max_retries] || 0
            unless @max_retries.is_a?(Integer) && @max_retries >= 0
                raise ArgumentError, "max_retries must be an Integer of 0 or more, got #{@max_retries.inspect}"
            end
            
            Payload.constants.each do |c|
                val = Payload.const_get(c)
                if val.is_a?(Class) && val < Payload::ARMObject
                    define_singleton_method(c) { Payload::ARMObjectWrapper.new(val, self) }
                end
            end
        end
        
        def _get_request(cls = nil)
            return Payload::ARMRequest.new(cls, self)
        end

        def attr
            Payload::AttrRoot.new
        end
        
        def query(cls)
            return self._get_request(cls)
        end

        def create(objects, idempotency_key: nil)
            headers = nil
            if idempotency_key
                headers = { 'Idempotency-Key' => idempotency_key }
            end
            return self._get_request().create(objects, headers)
        end

        def update(objects)
            return self._get_request().update_all(objects)
        end

        def delete(objects)
            return self._get_request().delete_all(objects)
        end

        def ==(other)
            return false unless other.is_a?(Session)

            # Compare the attributes for equality
            api_key == other.api_key &&
            api_url == other.api_url
        end

        def to_s
            "#{api_key} @ #{api_url}"
        end
    end
end
