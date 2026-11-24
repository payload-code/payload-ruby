require "payload"
require "payload/arm/object"
require 'base64'


RSpec.describe Payload::ARMRequest do

    describe "#select" do

        let(:instance) { described_class.new }

        context "when the user selects custom fields" do
            it "selects the requested fields" do
                instance.select('name', 'age')
                expect(instance.instance_variable_get(:@filters)).to eq({ "fields" => "name,age" })
                instance.select('count(id)', 'sum(amount)')
                expect(instance.instance_variable_get(:@filters)).to eq({ "fields" => "count(id),sum(amount)" })
            end

            it "builds the appropriate select request" do

                $test_id = 'acct_' + rand(9000000...9999999).to_s

                Payload::api_key = 'test_key'
                instance.instance_variable_set(:@cls, Payload::Customer)

                expect(instance).to receive(:_execute_request) do |http, request|
                    expect(request.method).to eq("GET")
                    expect(http.address).to eq("api.payload.com")
                    expect(Base64.decode64(request['authorization'].split(' ')[1]).split(':')[0]).to eq('test_key')
                    expect(request.path).to eq("/customers?fields=name%2Cage")

                    class MockResponse
                        def initialize
                        end

                        def code
                            '200'
                        end

                        def body
                            '{
                                "object": "list",
                                "values": [
                                    {"id": "' + $test_id + '", "object": "customer"}
                                ]
                            }'
                        end
                    end

                    MockResponse.new
                end
                
                custs = instance.select('name', 'age').all()

                expect(custs.size).to eq(1)
                expect(custs[0].object).to eq("customer")
                expect(custs[0].session).to eq(instance.instance_variable_get(:@session))
            end
        end
    end

    describe "#filter_by" do

        let(:instance) { described_class.new }
        
        context "when the user filters fields" do
            it "sets the given data as filters" do
                class TestObject < Payload::ARMObject
                    @poly = { "type" => "test" }
                end
                instance.instance_variable_set(:@cls, TestObject)

                instance.filter_by(name: "John", age: 30)
                expect(instance.instance_variable_get(:@filters)).to eq({name: "John", age: 30, "type" => "test"})
            end

            it "builds the appropriate filter_by request" do
                Payload::api_key = 'test_key'
                instance.instance_variable_set(:@cls, Payload::Customer)

                expect(instance).to receive(:_execute_request) do |http, request|
                    expect(request.method).to eq("GET")
                    expect(http.address).to eq("api.payload.com")
                    expect(Base64.decode64(request['authorization'].split(' ')[1]).split(':')[0]).to eq('test_key')
                    expect(request.path).to eq("/customers?name=John&age=30")

                    class MockResponse
                        def initialize
                        end

                        def code
                            '200'
                        end

                        def body
                            '{
                                "object": "list",
                                "values": [
                                    {
                                        "object": "customer"
                                    }
                                ]
                            }'
                        end
                    end

                    MockResponse.new
                end
                
                custs = instance.filter_by(name: "John", age: 30).all()

                expect(custs.size).to eq(1)
                expect(custs[0].object).to eq("customer")
                expect(custs[0].session).to eq(instance.instance_variable_get(:@session))
            end
        end
        
        context "when called multiple times" do
            it "merges all the given data into a single hash" do
                class TestObject < Payload::ARMObject
                    @poly = { "type" => "test" }
                end
                instance.instance_variable_set(:@cls, TestObject)
                
                instance.filter_by(name: "John", city: "San Francisco")
                instance.filter_by(age: ['<30', '>20'])
                expect(instance.instance_variable_get(:@filters)).to eq({name: "John", age: ['<30', '>20'], city: "San Francisco", "type" => "test"})
            end
        end
    end

    describe "#create" do

        let(:instance) { described_class.new }

        context "when the user creates an object" do
            it "executes the appropriate request and returns the appropriate object" do

                $test_id = 'acct_' + rand(9000000...9999999).to_s

                Payload::api_key = 'test_key'
                instance.instance_variable_set(:@cls, Payload::Customer)

                expect(instance).to receive(:_execute_request) do |http, request|
                    expect(request.method).to eq("POST")
                    expect(http.address).to eq("api.payload.com")
                    expect(Base64.decode64(request['authorization'].split(' ')[1]).split(':')[0]).to eq('test_key')
                    expect(request.path).to eq("/customers?")
                    expect(request.body).to eq("{\"type\":\"bill\",\"processing_id\":\"acct_3bz0zU99AX06SJwfMmfn0\",\"due_date\":\"2020-01-01\",\"items\":[{\"entry_type\":\"charge\",\"type\":\"item1\",\"amount\":29.99}],\"customer_id\":\"acct_3bW9JMoGYQul5fCIa9f8q\"}")

                    class MockResponse
                        def initialize
                        end

                        def code
                            '200'
                        end

                        def body
                            '{
                                "id": "' + $test_id + '",
                                "object": "customer"
                            }'
                        end
                    end

                    MockResponse.new
                end
                
                cust = instance.create(
                    type: 'bill',
                    processing_id: 'acct_3bz0zU99AX06SJwfMmfn0',
                    due_date: '2020-01-01',
                    items: [
                        Payload::ChargeItem.new(
                            type: 'item1',
                            amount: 29.99
                        )
                    ],
                    customer_id: 'acct_3bW9JMoGYQul5fCIa9f8q'
                )
                expect(cust.id).to eq($test_id)
                expect(cust.object).to eq("customer")
                expect(cust.session).to eq(instance.instance_variable_get(:@session))
            end
        end

        context "when the user creates multiple objects" do
            it "executes the appropriate request and returns the appropriate objects" do

                $test_id_a = 'acct_' + rand(9000000...9999999).to_s
                $test_id_b = 'acct_' + rand(9000000...9999999).to_s
                $test_id_c = 'acct_' + rand(9000000...9999999).to_s

                Payload::api_key = 'test_key'
                instance.instance_variable_set(:@cls, Payload::Customer)
            
                expect(instance).to receive(:_execute_request) do |http, request|
                    expect(request.method).to eq("POST")
                    expect(http.address).to eq("api.payload.com")
                    expect(Base64.decode64(request['authorization'].split(' ')[1]).split(':')[0]).to eq('test_key')
                    expect(request.path).to eq("/customers?")
                    expect(request.body).to eq("{\"object\":\"list\",\"values\":[{\"name\":\"John\",\"age\":30},{\"name\":\"Alice\",\"age\":25},{\"name\":\"Bob\",\"age\":35}]}")
            
                    class MockResponse
                        def initialize
                        end
                
                        def code
                            '200'
                        end
                
                        def body
                            '{
                            "object": "list",
                            "values": [
                                {"id": "' + $test_id_a + '", "object": "customer"},
                                {"id": "' + $test_id_b + '", "object": "customer"},
                                {"id": "' + $test_id_c + '", "object": "customer"}
                            ]
                            }'
                        end
                    end
            
                    MockResponse.new
                end
            
                customers = instance.create([{ name: "John", age: 30 }, { name: "Alice", age: 25 }, { name: "Bob", age: 35 }])
                expect(customers.size).to eq(3)
            
                expect(customers[0].id).to eq($test_id_a)
                expect(customers[0].object).to eq("customer")
                expect(customers[0].session).to eq(instance.instance_variable_get(:@session))
            
                expect(customers[1].id).to eq($test_id_b)
                expect(customers[1].object).to eq("customer")
                expect(customers[1].session).to eq(instance.instance_variable_get(:@session))
            
                expect(customers[2].id).to eq($test_id_c)
                expect(customers[2].object).to eq("customer")
                expect(customers[2].session).to eq(instance.instance_variable_get(:@session))
            end
        end
        
        context "when the user creates multiple objects using ARMObjects" do
            it "executes the appropriate request and returns the appropriate objects" do

                $test_id_a = 'acct_' + rand(9000000...9999999).to_s
                $test_id_b = 'acct_' + rand(9000000...9999999).to_s
                $test_id_c = 'acct_' + rand(9000000...9999999).to_s

                Payload::api_key = 'test_key'
                instance.instance_variable_set(:@cls, Payload::Customer)
            
                expect(instance).to receive(:_execute_request) do |http, request|
                    expect(request.method).to eq("POST")
                    expect(http.address).to eq("api.payload.com")
                    expect(Base64.decode64(request['authorization'].split(' ')[1]).split(':')[0]).to eq('test_key')
                    expect(request.path).to eq("/customers?")
                    expect(request.body).to eq("{\"object\":\"list\",\"values\":[{\"name\":\"John\",\"age\":30},{\"name\":\"Alice\",\"age\":25},{\"name\":\"Bob\",\"age\":35}]}")
            
                    class MockResponse
                        def initialize
                        end
                
                        def code
                            '200'
                        end
                
                        def body
                            '{
                                "object": "list",
                                "values": [
                                    {"id": "' + $test_id_a + '", "object": "customer"},
                                    {"id": "' + $test_id_b + '", "object": "customer"},
                                    {"id": "' + $test_id_c + '", "object": "customer"}
                                ]
                            }'
                        end
                    end
            
                    MockResponse.new
                end
            
                customers = instance.create([{ name: "John", age: 30 }, { name: "Alice", age: 25 }, { name: "Bob", age: 35 }])
                expect(customers.size).to eq(3)
            
                expect(customers[0].id).to eq($test_id_a)
                expect(customers[0].object).to eq("customer")
                expect(customers[0].session).to eq(instance.instance_variable_get(:@session))
            
                expect(customers[1].id).to eq($test_id_b)
                expect(customers[1].object).to eq("customer")
                expect(customers[1].session).to eq(instance.instance_variable_get(:@session))
            
                expect(customers[2].id).to eq($test_id_c)
                expect(customers[2].object).to eq("customer")
                expect(customers[2].session).to eq(instance.instance_variable_get(:@session))
            end
        end

        context "when the user creates a single ARMObject via Session#create" do
            it "executes the appropriate request and returns the appropriate object" do

                $test_access_token = 'tok_' + rand(900000..999999).to_s
                $test_refresh_token = 'ref_' + rand(900000..999999).to_s

                Payload::api_key = 'test_key'
                pl = Payload::Session.new('test_key', 'https://api.payload.com')

                expect_any_instance_of(Payload::ARMRequest).to receive(:_execute_request) do |_req, http, request|
                    expect(request.method).to eq("POST")
                    expect(http.address).to eq("api.payload.com")
                    expect(Base64.decode64(request['authorization'].split(' ')[1]).split(':')[0]).to eq('test_key')
                    expect(request.path).to eq("/oauth/token?")
                    expect(request.body).to eq("{\"code\":\"auth_code_123\",\"grant_type\":\"authorization_code\",\"client_id\":\"org_abc\",\"client_secret\":\"secret_key_xyz\"}")

                    class MockResponse
                        def initialize
                        end

                        def code
                            '200'
                        end

                        def body
                            '{
                                "object": "oauth_token",
                                "access_token": "' + $test_access_token + '",
                                "refresh_token": "' + $test_refresh_token + '"
                            }'
                        end
                    end

                    MockResponse.new
                end

                oauth_token = pl.create(Payload::OAuthToken.new({
                    code: 'auth_code_123',
                    grant_type: 'authorization_code',
                    client_id: 'org_abc',
                    client_secret: 'secret_key_xyz'
                }))

                expect(oauth_token).to be_a(Payload::OAuthToken)
                expect(oauth_token.object).to eq("oauth_token")
                expect(oauth_token.access_token).to eq($test_access_token)
                expect(oauth_token.refresh_token).to eq($test_refresh_token)
                expect(oauth_token.session).to eq(pl)
            end
        end
    end

    describe "idempotency_key" do
        let(:session) { Payload::Session.new('test_key', 'https://api.payload.com') }
        let(:sent_requests) { [] }

        before do
            response = double(code: '200', body: '{"id": "acct_1", "object": "customer"}')
            allow_any_instance_of(Payload::ARMRequest).to receive(:_execute_request) do |_req, _http, request|
                sent_requests << request
                response
            end
        end

        context "when passed to Session#create with an ARMObject" do
            before { session.create(Payload::Customer.new(name: 'Jane'), idempotency_key: 'order-abc-1234567') }

            it "sends the Idempotency-Key header" do
                expect(sent_requests.last['Idempotency-Key']).to eq('order-abc-1234567')
            end

            it "leaves the request body unchanged" do
                expect(JSON.parse(sent_requests.last.body)).to eq({ 'name' => 'Jane' })
            end
        end

        context "when omitted from Session#create" do
            before { session.create(Payload::Customer.new(name: 'Jane')) }

            it "does not send the Idempotency-Key header" do
                expect(sent_requests.last['Idempotency-Key']).to be_nil
            end
        end

        context "when the session has an api_version" do
            let(:session) { Payload::Session.new('test_key', 'https://api.payload.com', '2.1') }

            before { session.create(Payload::Customer.new(name: 'Jane'), idempotency_key: 'order-abc-1234567') }

            it "sends both the X-API-Version and Idempotency-Key headers" do
                expect(sent_requests.last['X-API-Version']).to eq('2.1')
                expect(sent_requests.last['Idempotency-Key']).to eq('order-abc-1234567')
            end
        end

        {
            'IdempotencyInProgress' => ['409', Payload::IdempotencyInProgress],
            'IdempotencyUnreplayable' => ['409', Payload::IdempotencyUnreplayable],
            'IdempotencyKeyReused' => ['422', Payload::IdempotencyKeyReused],
            'ServiceUnavailable' => ['503', Payload::ServiceUnavailable],
        }.each do |error_type, (status, error_class)|
            context "when the API responds with #{status} #{error_type}" do
                before do
                    error_body = { 'object' => 'error', 'error_type' => error_type, 'error_description' => 'nope' }
                    allow_any_instance_of(Payload::ARMRequest).to receive(:_execute_request)
                        .and_return(double(code: status, body: error_body.to_json))
                end

                it "raises #{error_class}" do
                    expect {
                        session.create(Payload::Customer.new(name: 'Jane'), idempotency_key: 'order-abc-1234567')
                    }.to raise_error(error_class, 'nope')
                end
            end
        end
    end

    describe "max_retries" do
        let(:max_retries) { 2 }
        let(:session) { Payload::Session.new('test_key', 'https://api.payload.com', max_retries: max_retries) }
        let(:customer) { Payload::Customer.new(name: 'Jane') }
        let(:sent_requests) { [] }
        let(:sleeps) { [] }
        let(:outcomes) { [] }
        let(:ok_response) { double(code: '200', body: '{"id": "acct_1", "object": "customer"}') }
        let(:uuid_pattern) { /\A\h{8}-\h{4}-\h{4}-\h{4}-\h{12}\z/ }

        def error_response(status, error_type)
            body = { 'object' => 'error', 'error_type' => error_type, 'error_description' => 'nope' }
            double(code: status, body: body.to_json)
        end

        before do
            allow_any_instance_of(Payload::ARMRequest).to receive(:sleep) { |_req, seconds| sleeps << seconds }
            allow_any_instance_of(Payload::ARMRequest).to receive(:_execute_request) do |_req, _http, request|
                sent_requests << request
                outcome = outcomes.shift
                raise outcome if outcome.is_a?(Exception)
                outcome
            end
        end

        context "when the caller passes an idempotency_key" do
            it "keeps the caller's key" do
                outcomes << ok_response
                session.create(customer, idempotency_key: 'order-abc-1234567')
                expect(sent_requests.last['Idempotency-Key']).to eq('order-abc-1234567')
            end
        end

        context "when the caller does not pass an idempotency_key" do
            it "sends a generated UUID as the Idempotency-Key" do
                outcomes << ok_response
                session.create(customer)
                expect(sent_requests.last['Idempotency-Key']).to match(uuid_pattern)
            end

            it "sends a generated key for a bulk create and leaves the rejection to the API" do
                outcomes << error_response('400', 'BadRequest')
                expect {
                    session.create([customer, Payload::Customer.new(name: 'John')])
                }.to raise_error(Payload::BadRequest)
                expect(sent_requests.last['Idempotency-Key']).to match(uuid_pattern)
                expect(sent_requests.size).to eq(1)
            end
        end

        context "when the API rejects the key for the resource" do
            it "raises the API error and does not retry" do
                body = {
                    'object' => 'error',
                    'error_type' => 'BadRequest',
                    'error_description' => 'Idempotency-Key is not supported for this resource',
                }
                outcomes << double(code: '400', body: body.to_json)
                expect { session.create(customer) }.to raise_error(
                    Payload::BadRequest, /not supported for this resource/
                )
                expect(sent_requests.size).to eq(1)
            end
        end

        context "when max_retries is 0" do
            let(:max_retries) { 0 }

            it "does not send a generated key" do
                outcomes << ok_response
                session.create(customer)
                expect(sent_requests.last['Idempotency-Key']).to be_nil
            end

            it "does not send a generated key from a resource create" do
                outcomes << ok_response
                session.Customer.create(name: 'Jane')
                expect(sent_requests.last['Idempotency-Key']).to be_nil
            end

            it "does not retry a network error even with a caller key" do
                outcomes << Errno::ECONNRESET.new
                expect {
                    session.create(customer, idempotency_key: 'order-abc-1234567')
                }.to raise_error(Errno::ECONNRESET)
                expect(sent_requests.size).to eq(1)
            end
        end

        context "when a network error is followed by a success" do
            before do
                outcomes << Errno::ECONNRESET.new << ok_response
            end

            it "retries and returns the created object" do
                result = session.create(customer)
                expect(result).to be_a(Payload::Customer)
                expect(sent_requests.size).to eq(2)
            end

            it "waits between attempts" do
                session.create(customer)
                expect(sleeps.size).to eq(1)
                expect(sleeps.first).to be_between(0.25, 0.5)
            end
        end

        context "when every attempt hits a network error" do
            before do
                outcomes << Net::ReadTimeout.new << Net::ReadTimeout.new << Net::ReadTimeout.new
            end

            it "raises ConnectionError carrying the key that was sent" do
                expect { session.create(customer) }.to raise_error(Payload::ConnectionError) do |error|
                    expect(error.idempotency_key).to eq(sent_requests.last['Idempotency-Key'])
                    expect(error.idempotency_key).to match(uuid_pattern)
                    expect(error.cause).to be_a(Net::ReadTimeout)
                end
            end

            it "makes max_retries + 1 attempts" do
                expect { session.create(customer) }.to raise_error(Payload::ConnectionError)
                expect(sent_requests.size).to eq(3)
            end

            it "keeps the caller's key on the error" do
                expect {
                    session.create(customer, idempotency_key: 'order-abc-1234567')
                }.to raise_error(Payload::ConnectionError) { |error|
                    expect(error.idempotency_key).to eq('order-abc-1234567')
                }
            end
        end

        context "when the API responds with a retryable error" do
            [
                ['503', 'ServiceUnavailable'],
                ['409', 'IdempotencyInProgress'],
            ].each do |status, error_type|
                it "retries #{status} #{error_type} and returns the created object" do
                    outcomes << error_response(status, error_type) << ok_response
                    expect(session.create(customer)).to be_a(Payload::Customer)
                    expect(sent_requests.size).to eq(2)
                end
            end

            it "raises the API error with the key once retries run out" do
                3.times { outcomes << error_response('503', 'ServiceUnavailable') }
                expect { session.create(customer) }.to raise_error(Payload::ServiceUnavailable) { |error|
                    expect(error.idempotency_key).to match(uuid_pattern)
                }
                expect(sent_requests.size).to eq(3)
            end
        end

        context "when the API responds with an error that retrying cannot fix" do
            {
                'IdempotencyKeyReused' => ['422', Payload::IdempotencyKeyReused],
                'IdempotencyUnreplayable' => ['409', Payload::IdempotencyUnreplayable],
                'BadRequest' => ['400', Payload::BadRequest],
            }.each do |error_type, (status, error_class)|
                it "does not retry #{status} #{error_type}" do
                    outcomes << error_response(status, error_type)
                    expect { session.create(customer) }.to raise_error(error_class)
                    expect(sent_requests.size).to eq(1)
                end
            end
        end

        context "when the create does not go through Session#create" do
            it "sends a generated key and retries" do
                outcomes << Errno::ECONNRESET.new << ok_response
                expect(session.Customer.create(name: 'Jane')).to be_a(Payload::Customer)
                expect(sent_requests.size).to eq(2)
                expect(sent_requests.last['Idempotency-Key']).to match(uuid_pattern)
            end

            it "raises ConnectionError carrying the generated key when retries run out" do
                3.times { outcomes << Errno::ECONNRESET.new }
                expect { session.Customer.create(name: 'Jane') }.to raise_error(Payload::ConnectionError) { |error|
                    expect(error.idempotency_key).to eq(sent_requests.last['Idempotency-Key'])
                }
            end
        end

        context "when a proxy returns a page that is not JSON" do
            let(:proxy_page) { double(code: '502', body: '<html>Bad Gateway</html>') }

            it "retries and returns the created object" do
                outcomes << proxy_page << ok_response
                expect(session.create(customer)).to be_a(Payload::Customer)
                expect(sent_requests.size).to eq(2)
            end

            it "raises UnknownResponse with the status and the key once retries run out" do
                3.times { outcomes << proxy_page }
                expect { session.create(customer) }.to raise_error(Payload::UnknownResponse, /HTTP 502/) { |error|
                    expect(error.idempotency_key).to match(uuid_pattern)
                }
                expect(sent_requests.size).to eq(3)
            end

            context "and max_retries is 0" do
                let(:max_retries) { 0 }

                it "raises UnknownResponse without retrying" do
                    outcomes << proxy_page
                    expect { session.create(customer) }.to raise_error(Payload::UnknownResponse, /HTTP 502/)
                    expect(sent_requests.size).to eq(1)
                end
            end
        end

        context "when a GET hits a network error" do
            it "does not retry" do
                outcomes << Errno::ECONNRESET.new
                expect { session.Customer.get('acct_1') }.to raise_error(Errno::ECONNRESET)
                expect(sent_requests.size).to eq(1)
            end
        end
    end

    describe "#get" do

        let(:instance) { described_class.new }

        context "when the user gets an object" do

            it "executes the appropriate request and returns the appropriate object" do

                $test_id = 'acct_' + rand(9000000...9999999).to_s

                Payload::api_key = 'test_key'
                instance.instance_variable_set(:@cls, Payload::Customer)

                expect(instance).to receive(:_execute_request) do |http, request|
                    expect(request.method).to eq("GET")
                    expect(http.address).to eq("api.payload.com")
                    expect(Base64.decode64(request['authorization'].split(' ')[1]).split(':')[0]).to eq('test_key')
                    expect(request.path).to eq("/customers/" + $test_id + "?")

                    class MockResponse
                        def initialize
                        end

                        def code
                            '200'
                        end

                        def body
                            '{
                                "id": "' + $test_id + '",
                                "object": "customer"
                            }'
                        end
                    end

                    MockResponse.new
                end
                
                cust = instance.get($test_id)
                expect(cust.id).to eq($test_id)
                expect(cust.object).to eq("customer")
                expect(cust.session).to eq(instance.instance_variable_get(:@session))
            end
        end
    end

    describe "#update" do

        let(:instance) { described_class.new }

        context "when the user updates an object" do

            it "executes the appropriate request and returns the appropriate object" do

                $test_id = 'acct_' + rand(9000000...9999999).to_s

                Payload::api_key = 'test_key'
                instance.instance_variable_set(:@cls, Payload::Customer)

                expect_any_instance_of(Payload::ARMRequest).to receive(:_execute_request) do |inst, http, request|
                    expect(request.method).to eq("PUT")
                    expect(http.address).to eq("api.payload.com")
                    expect(Base64.decode64(request['authorization'].split(' ')[1]).split(':')[0]).to eq('test_key')
                    expect(request.path).to eq("/customers/" + $test_id + "?")
                    expect(request.body).to eq("{\"name\":\"John\",\"age\":30}")

                    class MockResponse
                        def initialize
                        end

                        def code
                            '200'
                        end

                        def body
                            '{
                                "id": "' + $test_id + '",
                                "object": "customer"
                            }'
                        end
                    end

                    MockResponse.new
                end

                cust = Payload::Customer.new(id: $test_id).update(name: "John", age: 30)
                expect(cust.id).to eq($test_id)
                expect(cust.object).to eq("customer")
                expect(cust.session).to eq(instance.instance_variable_get(:@session))
            end
        end

        context "when the user updates an object that is part of a session" do

            it "executes the appropriate request and returns the appropriate object" do

                $test_id = 'acct_' + rand(9000000...9999999).to_s

                Payload::api_key = 'test_key'
                instance = Payload::Session.new('session_key', 'https://sandbox.payload.com')

                cust = Payload::Customer.new({id: $test_id})
                cust.set_session(instance)

                expect_any_instance_of(Payload::ARMRequest).to receive(:_execute_request) do |inst, http, request|
                    expect(request.method).to eq("PUT")
                    expect(http.address).to eq("sandbox.payload.com")
                    expect(Base64.decode64(request['authorization'].split(' ')[1]).split(':')[0]).to eq('session_key')
                    expect(request.path).to eq("/customers/" + $test_id + "?")
                    expect(request.body).to eq("{\"name\":\"John\",\"age\":30}")

                    class MockResponse
                        def initialize
                        end

                        def code
                            '200'
                        end

                        def body
                            '{
                                "id": "' + $test_id + '",
                                "object": "customer"
                            }'
                        end
                    end

                    MockResponse.new
                end

                cust.update(name: "John", age: 30)
            end
        end

        context "when the user updates multiple objects" do

            it "executes the appropriate request and returns the appropriate objects" do

                $test_id_a = 'acct_' + rand(9000000...9999999).to_s
                $test_id_b = 'acct_' + rand(9000000...9999999).to_s
                $test_id_c = 'acct_' + rand(9000000...9999999).to_s

                Payload::api_key = 'test_key'
                instance.instance_variable_set(:@cls, Payload::Customer)

                expect_any_instance_of(Payload::ARMRequest).to receive(:_execute_request) do |inst, http, request|
                    expect(request.method).to eq("PUT")
                    expect(http.address).to eq("api.payload.com")
                    expect(Base64.decode64(request['authorization'].split(' ')[1]).split(':')[0]).to eq('test_key')
                    expect(request.path).to eq("/customers?")
                    expect(request.body).to eq("{\"object\":\"list\",\"values\":[{\"name\":\"John\",\"age\":30,\"id\":\"" + $test_id_a + "\"},{\"name\":\"Alice\",\"age\":25,\"id\":\"" + $test_id_b + "\"},{\"name\":\"Bob\",\"age\":35,\"id\":\"" + $test_id_c + "\"}]}")

                    class MockResponse
                        def initialize
                        end

                        def code
                            '200'
                        end

                        def body
                            '{
                                "object": "list",
                                "values": [
                                    {"id": "' + $test_id_a + '", "object": "customer"},
                                    {"id": "' + $test_id_b + '", "object": "customer"},
                                    {"id": "' + $test_id_c + '", "object": "customer"}
                                ]
                            }'
                        end
                    end

                    MockResponse.new
                end

                custs = Payload::update([
                    [Payload::Customer.new(id: $test_id_a), { name: "John", age: 30 }],
                    [Payload::Customer.new(id: $test_id_b), { name: "Alice", age: 25 }],
                    [Payload::Customer.new(id: $test_id_c), { name: "Bob", age: 35 }]
                ])

                expect(custs.size).to eq(3)

                expect(custs[0].id).to eq($test_id_a)
                expect(custs[0].object).to eq("customer")
                expect(custs[0].session).to eq(instance.instance_variable_get(:@session))

                expect(custs[1].id).to eq($test_id_b)
                expect(custs[1].object).to eq("customer")
                expect(custs[1].session).to eq(instance.instance_variable_get(:@session))

                expect(custs[2].id).to eq($test_id_c)
                expect(custs[2].object).to eq("customer")
                expect(custs[2].session).to eq(instance.instance_variable_get(:@session))
            end
        end

        context "when the user updates multiple objects via query" do

            it "executes the appropriate request and returns the appropriate objects" do

                $test_id = 'acct_' + rand(9000000...9999999).to_s

                Payload::api_key = 'test_key'
                instance.instance_variable_set(:@cls, Payload::Customer)

                expect_any_instance_of(Payload::ARMRequest).to receive(:_execute_request) do |inst, http, request|
                    expect(request.method).to eq("PUT")
                    expect(http.address).to eq("api.payload.com")
                    expect(Base64.decode64(request['authorization'].split(' ')[1]).split(':')[0]).to eq('test_key')
                    expect(request.path).to eq("/customers?name=John+Smith&mode=query")
                    expect(request.body).to eq("{\"name\":\"John\",\"age\":30}")

                    class MockResponse
                        def initialize
                        end

                        def code
                            '200'
                        end

                        def body
                            '{
                                "object": "list",
                                "values": [
                                    {"id": "' + $test_id + '", "object": "customer"}
                                ]
                            }'
                        end
                    end

                    MockResponse.new
                end

                custs = Payload::Customer.
                    filter_by(name: 'John Smith').
                    update(name: "John", age: 30)

                expect(custs.size).to eq(1)

                expect(custs[0].id).to eq($test_id)
                expect(custs[0].object).to eq("customer")
                expect(custs[0].session).to eq(instance.instance_variable_get(:@session))
            end
        end
    end

    describe "#delete" do

        let(:instance) { described_class.new }

        context "when the user deletes an object" do

            it "executes the appropriate request and returns the appropriate object" do

                $test_id = 'acct_' + rand(9000000...9999999).to_s

                Payload::api_key = 'test_key'

                expect_any_instance_of(Payload::ARMRequest).to receive(:_execute_request) do |inst, http, request|
                    expect(request.method).to eq("DELETE")
                    expect(http.address).to eq("api.payload.com")
                    expect(Base64.decode64(request['authorization'].split(' ')[1]).split(':')[0]).to eq('test_key')
                    expect(request.path).to eq("/customers/" + $test_id + "?")
                    expect(request.body).to eq(nil)

                    class MockResponse
                        def initialize
                        end

                        def code
                            '200'
                        end

                        def body
                            '{
                                "id": "' + $test_id + '",
                                "object": "customer"
                            }'
                        end
                    end

                    MockResponse.new
                end

                cust = Payload::Customer.new(id: $test_id).delete()
                expect(cust.id).to eq($test_id)
                expect(cust.object).to eq("customer")
                expect(cust.session).to eq(instance.instance_variable_get(:@session))
            end
        end

        context "when the user updates an object that is part of a session" do

            it "executes the appropriate request and returns the appropriate object" do

                $test_id = 'acct_' + rand(9000000...9999999).to_s

                Payload::api_key = 'test_key'
                instance = Payload::Session.new('session_key', 'https://sandbox.payload.com')

                cust = Payload::Customer.new({id: $test_id})
                cust.set_session(instance)

                expect_any_instance_of(Payload::ARMRequest).to receive(:_execute_request) do |inst, http, request|
                    expect(request.method).to eq("DELETE")
                    expect(http.address).to eq("sandbox.payload.com")
                    expect(Base64.decode64(request['authorization'].split(' ')[1]).split(':')[0]).to eq('session_key')
                    expect(request.path).to eq("/customers/" + $test_id + "?")
                    expect(request.body).to eq(nil)

                    class MockResponse
                        def initialize
                        end

                        def code
                            '200'
                        end

                        def body
                            '{
                                "id": "' + $test_id + '",
                                "object": "customer"
                            }'
                        end
                    end

                    MockResponse.new
                end

                cust.delete()
            end
        end

        context "when the user deletes multiple objects" do

            it "executes the appropriate request and returns the appropriate objects" do

                $test_id_a = 'acct_' + rand(9000000...9999999).to_s
                $test_id_b = 'acct_' + rand(9000000...9999999).to_s
                $test_id_c = 'acct_' + rand(9000000...9999999).to_s

                Payload::api_key = 'test_key'
                instance.instance_variable_set(:@cls, Payload::Customer)

                expect_any_instance_of(Payload::ARMRequest).to receive(:_execute_request) do |inst, http, request|
                    expect(request.method).to eq("DELETE")
                    expect(http.address).to eq("api.payload.com")
                    expect(Base64.decode64(request['authorization'].split(' ')[1]).split(':')[0]).to eq('test_key')
                    expect(request.path).to eq("/customers?")
                    expect(request.body).to eq("{\"object\":\"list\",\"values\":[{\"id\":\"" + $test_id_a + "\"},{\"id\":\"" + $test_id_b + "\"},{\"id\":\"" + $test_id_c + "\"}]}")

                    class MockResponse
                        def initialize
                        end

                        def code
                            '200'
                        end

                        def body
                            '{
                                "object": "list",
                                "values": [
                                    {"id": "' + $test_id_a + '", "object": "customer"},
                                    {"id": "' + $test_id_b + '", "object": "customer"},
                                    {"id": "' + $test_id_c + '", "object": "customer"}
                                ]
                            }'
                        end
                    end

                    MockResponse.new
                end

                custs = Payload::delete([
                    Payload::Customer.new(id: $test_id_a),
                    Payload::Customer.new(id: $test_id_b),
                    Payload::Customer.new(id: $test_id_c)
                ])

                expect(custs.size).to eq(3)

                expect(custs[0].id).to eq($test_id_a)
                expect(custs[0].object).to eq("customer")
                expect(custs[0].session).to eq(instance.instance_variable_get(:@session))

                expect(custs[1].id).to eq($test_id_b)
                expect(custs[1].object).to eq("customer")
                expect(custs[1].session).to eq(instance.instance_variable_get(:@session))

                expect(custs[2].id).to eq($test_id_c)
                expect(custs[2].object).to eq("customer")
                expect(custs[2].session).to eq(instance.instance_variable_get(:@session))
            end
        end

        context "when the user deletes multiple objects via query" do

            it "executes the appropriate request and returns the appropriate objects" do

                $test_id_a = 'acct_' + rand(9000000...9999999).to_s
                $test_id_b = 'acct_' + rand(9000000...9999999).to_s
                $test_id_c = 'acct_' + rand(9000000...9999999).to_s

                Payload::api_key = 'test_key'
                instance.instance_variable_set(:@cls, Payload::Customer)

                expect_any_instance_of(Payload::ARMRequest).to receive(:_execute_request) do |inst, http, request|
                    expect(request.method).to eq("DELETE")
                    expect(http.address).to eq("api.payload.com")
                    expect(Base64.decode64(request['authorization'].split(' ')[1]).split(':')[0]).to eq('test_key')
                    expect(request.path).to eq("/customers?name=John+Smith&mode=query")
                    expect(request.body).to eq(nil)

                    class MockResponse
                        def initialize
                        end

                        def code
                            '200'
                        end

                        def body
                            '{
                                "object": "list",
                                "values": [
                                    {"id": "' + $test_id_a + '", "object": "customer"},
                                    {"id": "' + $test_id_b + '", "object": "customer"},
                                    {"id": "' + $test_id_c + '", "object": "customer"}
                                ]
                            }'
                        end
                    end

                    MockResponse.new
                end

                custs = Payload::Customer.
                    filter_by(name: 'John Smith').
                    delete()

                expect(custs.size).to eq(3)

                expect(custs[0].id).to eq($test_id_a)
                expect(custs[0].object).to eq("customer")
                expect(custs[0].session).to eq(instance.instance_variable_get(:@session))

                expect(custs[1].id).to eq($test_id_b)
                expect(custs[1].object).to eq("customer")
                expect(custs[1].session).to eq(instance.instance_variable_get(:@session))

                expect(custs[2].id).to eq($test_id_c)
                expect(custs[2].object).to eq("customer")
                expect(custs[2].session).to eq(instance.instance_variable_get(:@session))
            end
        end
    end

    describe "API version header functionality" do

        # Mock object for testing
        class MockObject < Payload::ARMObject
            @spec = { 'object' => 'mock_object', 'endpoint' => '/mock' }
        end

        context "when session.api_version is set" do
            it "includes X-API-Version header in GET requests" do
                $test_id = 'mock_' + rand(9000000...9999999).to_s

                session = Payload::Session.new('test_key', 'https://api.test.com', '2.1')
                instance = Payload::ARMRequest.new(MockObject, session)

                expect(instance).to receive(:_execute_request) do |http, request|
                    expect(request.method).to eq("GET")
                    expect(request['X-API-Version']).to eq('2.1')

                    class MockResponse
                        def initialize
                        end

                        def code
                            '200'
                        end

                        def body
                            '{
                                "object": "mock_object",
                                "id": "' + $test_id + '"
                            }'
                        end
                    end

                    MockResponse.new
                end

                instance.get($test_id)
            end
        end

        context "when session.api_version is nil" do
            it "does not include X-API-Version header" do
                $test_id = 'mock_' + rand(9000000...9999999).to_s

                session = Payload::Session.new('test_key', 'https://api.test.com', nil)
                instance = Payload::ARMRequest.new(MockObject, session)

                expect(instance).to receive(:_execute_request) do |http, request|
                    expect(request.method).to eq("GET")
                    expect(request['X-API-Version']).to be_nil

                    class MockResponse
                        def initialize
                        end

                        def code
                            '200'
                        end

                        def body
                            '{
                                "object": "mock_object",
                                "id": "' + $test_id + '"
                            }'
                        end
                    end

                    MockResponse.new
                end

                instance.get($test_id)
            end
        end

        context "when no session is provided" do
            it "uses global Payload.api_version" do
                $test_id = 'mock_' + rand(9000000...9999999).to_s

                # Set global api_version
                original_version = Payload.api_version
                Payload.api_version = '2.2'

                # Create request without session (will use global Payload module)
                instance = Payload::ARMRequest.new(MockObject, nil)

                expect(instance).to receive(:_execute_request) do |http, request|
                    expect(request.method).to eq("GET")
                    expect(request['X-API-Version']).to eq('2.2')

                    class MockResponse
                        def initialize
                        end

                        def code
                            '200'
                        end

                        def body
                            '{
                                "object": "mock_object",
                                "id": "' + $test_id + '"
                            }'
                        end
                    end

                    MockResponse.new
                end

                instance.get($test_id)

                # Restore original version
                Payload.api_version = original_version
            end
        end

        context "when making POST requests" do
            it "includes X-API-Version header" do
                $test_id = 'mock_' + rand(9000000...9999999).to_s

                session = Payload::Session.new('test_key', 'https://api.test.com', '2.3')
                instance = Payload::ARMRequest.new(MockObject, session)

                expect(instance).to receive(:_execute_request) do |http, request|
                    expect(request.method).to eq("POST")
                    expect(request['X-API-Version']).to eq('2.3')

                    class MockResponse
                        def initialize
                        end

                        def code
                            '200'
                        end

                        def body
                            '{
                                "object": "mock_object",
                                "id": "' + $test_id + '"
                            }'
                        end
                    end

                    MockResponse.new
                end

                instance.create({ field: 'value' })
            end
        end

        context "when making PUT requests" do
            it "includes X-API-Version header" do
                $test_id = 'mock_' + rand(9000000...9999999).to_s

                session = Payload::Session.new('test_key', 'https://api.test.com', '2.4')
                instance = Payload::ARMRequest.new(MockObject, session)

                expect(instance).to receive(:_execute_request) do |http, request|
                    expect(request.method).to eq("PUT")
                    expect(request['X-API-Version']).to eq('2.4')

                    class MockResponse
                        def initialize
                        end

                        def code
                            '200'
                        end

                        def body
                            '{
                                "object": "mock_object",
                                "id": "' + $test_id + '"
                            }'
                        end
                    end

                    MockResponse.new
                end

                instance.update(field: 'new_value')
            end
        end

        context "when making DELETE requests" do
            it "includes X-API-Version header" do
                $test_id = 'mock_' + rand(9000000...9999999).to_s

                session = Payload::Session.new('test_key', 'https://api.test.com', '2.5')

                # Create mock object to delete
                mock_obj = MockObject.new({ id: $test_id })
                mock_obj.set_session(session)

                expect_any_instance_of(Payload::ARMRequest).to receive(:_execute_request) do |inst, http, request|
                    expect(request.method).to eq("DELETE")
                    expect(request['X-API-Version']).to eq('2.5')

                    class MockResponse
                        def initialize
                        end

                        def code
                            '200'
                        end

                        def body
                            '{
                                "object": "mock_object",
                                "id": "' + $test_id + '"
                            }'
                        end
                    end

                    MockResponse.new
                end

                mock_obj.delete
            end
        end

        context "when custom headers are provided" do
            it "merges X-API-Version header with existing headers" do
                $test_id = 'mock_' + rand(9000000...9999999).to_s

                session = Payload::Session.new('test_key', 'https://api.test.com', '2.6')
                instance = Payload::ARMRequest.new(MockObject, session)

                expect(instance).to receive(:_execute_request) do |http, request|
                    expect(request.method).to eq("POST")
                    # Verify both Content-Type and X-API-Version headers are present
                    expect(request['Content-Type']).to eq('application/json')
                    expect(request['X-API-Version']).to eq('2.6')

                    class MockResponse
                        def initialize
                        end

                        def code
                            '200'
                        end

                        def body
                            '{
                                "object": "mock_object",
                                "id": "' + $test_id + '"
                            }'
                        end
                    end

                    MockResponse.new
                end

                instance.create({ field: 'value' })
            end
        end
    end

    describe "default endpoint pluralization (object name → path)" do
        context "when spec object name ends with 's' (e.g. processing_settings)" do
            it "uses object name as path segment without appending 's'" do
                klass = Class.new(Payload::ARMObject) do
                    @spec = { "object" => "processing_settings" }
                end
                session = Payload::Session.new("test_key", "https://api.test.com")
                instance = Payload::ARMRequest.new(klass, session)

                expect(instance).to receive(:_execute_request) do |_http, request|
                    expect(request.path).to start_with("/processing_settings/")
                    expect(request.path).not_to include("processing_settingss")
                    double(code: "200", body: '{"object":"processing_settings","id":"ps_123"}')
                end

                instance.get("ps_123")
            end
        end

        context "when spec object name does not end with 's' (e.g. transaction)" do
            it "appends 's' to build path segment" do
                klass = Class.new(Payload::ARMObject) do
                    @spec = { "object" => "transaction" }
                end
                session = Payload::Session.new("test_key", "https://api.test.com")
                instance = Payload::ARMRequest.new(klass, session)

                expect(instance).to receive(:_execute_request) do |_http, request|
                    expect(request.path).to start_with("/transactions/")
                    double(code: "200", body: '{"object":"transaction","id":"txn_456"}')
                end

                instance.get("txn_456")
            end
        end
    end
end
