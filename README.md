# Payload RubyGem

A RubyGem for integrating [Payload](https://payload.com).

## Installation

To install using [Bundler](https://bundler.io):

```ruby
gem 'payload-api', '~> 0.7.0'
```

To install using gem:

```bash
gem install payload-api
```

## Get Started

Once Payload has been added to your Gemfile and installed, use `require` as shown below to import it into your project.

```ruby
require 'payload'
```

### API Authentication

To authenticate with the Payload API, you'll need a live or test API key. API
keys are accessible from within the Payload dashboard.

```ruby
require 'payload'
Payload.api_key = 'secret_key_3bW9JMZtPVDOfFNzwRdfE'
```

### API Versioning

The Payload API supports multiple versions. You can specify which version to use when making requests:

```ruby
require 'payload'
Payload.api_key = 'secret_key_3bW9JMZtPVDOfFNzwRdfE'
Payload.api_version = 'v2'  # Use API v2
```

Or with sessions:

```ruby
pl = Payload::Session.new(
    'secret_key_3bW9JMZtPVDOfFNzwRdfE',
    api_version: 'v2'
)
```

API v2 introduces new objects including `Profile`, `Intent`, `Entity`, `Transfer`, `ProcessingAgreement`, and more. See the [Payload API Documentation](https://docs.payload.com) for details on API versions.

### Creating an Object

Interfacing with the Payload API is done primarily through Payload Objects. Below is an example of
creating a customer using the `Payload::Customer` object.

```ruby
# Create a Customer
customer = Payload::Customer.create(
	email: 'matt.perez@example.com',
	name: 'Matt Perez'
)
```

```ruby
# Create a Payment
payment = Payload::Payment.create(
    amount: 100.0,
    payment_method: Payload::Card(
        card_number: '4242 4242 4242 4242'
    )
)
```

### Retrying Creates Safely

Pass an `idempotency_key` to `Session#create` to retry a create without duplicating the object.
See the [Idempotency documentation](https://docs.payload.com/v2/api-reference/idempotency-key)
for key rules and responses.

```ruby
pl = Payload::Session.new(
    'secret_key_3bW9JMZtPVDOfFNzwRdfE',
    api_version: 'v2'
)

transaction = pl.create(
    Payload::Transaction.new(
        type: 'payment',
        amount: 150.00,
        sender: {
            method: {
                type: 'card',
                card: {
                    card_number: '4111111111111111',
                    expiry: '12/25',
                    card_code: '123'
                },
                billing_address: {
                    postal_code: '12345'
                }
            }
        },
        receiver: {
            account_id: 'acct_receiver123'
        }
    ),
    idempotency_key: 'order-7f3a9b2c1d0e4f5a'
)
```

#### Automatic Retries

Optionally set `max_retries` on the session to retry a failed create. When
set above `0`, every create on the session sends an `Idempotency-Key` (the key you
pass to `pl.create`, or a generated one if none is provided) and retries transient
failures with that same key. Pass your own `idempotency_key` if you need to retry
across process restarts.

```ruby
pl = Payload::Session.new(
    'secret_key_3bW9JMZtPVDOfFNzwRdfE',
    api_version: 'v2',
    max_retries: 2
)

begin
    transaction = pl.create(
        Payload::Transaction.new(
            type: 'payment',
            amount: 150.00,
            sender: {
                method: {
                    type: 'card',
                    card: {
                        card_number: '4111111111111111',
                        expiry: '12/25',
                        card_code: '123'
                    },
                    billing_address: {
                        postal_code: '12345'
                    }
                }
            },
            receiver: {
                account_id: 'acct_receiver123'
            }
        )
    )
rescue Payload::ConnectionError => e
    puts e.idempotency_key
end
```

### Accessing Object Attributes

Object attributes are accessible through both dot and bracket notation.

```ruby
customer.name
customer['name']
```

### Updating an Object

Updating an object is a simple call to the `update` object method.

```ruby
# Updating a customer's email
customer.update( email: 'matt.perez@newwork.com' )
```

### Selecting Objects

Objects can be selected using any of their attributes.

```ruby
# Select a customer by email
customers = Payload::Customer.filter_by(
    email: 'matt.perez@example.com'
)
```

## Documentation

To get further information on Payload's RubyGem and API capabilities,
visit the unabridged [Payload Documentation](https://docs.payload.com/?ruby).
