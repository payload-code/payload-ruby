require 'payload'
require 'payload/arm/object'
require 'json'
require_relative '../../support/helpers'

RSpec.describe 'Dispute Tests - V2' do
  include_context 'test helpers'

  let(:session) { Payload::Session.new(Payload.api_key, Payload.api_url, 2) }

  def mock_response(body, code: '200')
    double('response', code: code, body: body.to_json)
  end

  def expect_request(method, path, response)
    expect_any_instance_of(Payload::ARMRequest).to receive(:_execute_request) do |_, _http, request|
      expect(request.method).to eq(method)
      expect(request.path.delete_suffix('?')).to eq(path)
      yield request if block_given?
      mock_response(response)
    end
  end

  describe 'object mapping' do
    {
      Payload::Dispute => ['dispute', '/disputes/obj_1'],
      Payload::DisputeStage => ['dispute_stage', '/dispute_stages/obj_1'],
      Payload::DisputeResponse => ['dispute_response', '/dispute_responses/obj_1'],
      Payload::DisputeAttachment => ['dispute_attachment', '/dispute_attachments/obj_1'],
    }.each do |cls, (object, path)|
      it "gets a #{cls.name.split('::').last} from #{path.sub('/obj_1', '')}" do
        expect_request('GET', path, { id: 'obj_1', object: object })
        expect(session.send(cls.name.split('::').last).get('obj_1')).to be_a(cls)
      end
    end
  end

  describe 'stubbed requests' do
    it 'lists disputes filtered by status' do
      expect_request('GET', '/disputes?status=open', {
        object: 'list',
        values: [{ id: 'dis_1', object: 'dispute', status: 'open', stages: [{ type: 'pending' }] }],
      })

      disputes = session.Dispute.filter_by(status: 'open').all

      expect(disputes.length).to eq(1)
      expect(disputes[0]).to be_a(Payload::Dispute)
      expect(disputes[0].stages[0]['type']).to eq('pending')
    end

    it 'forfeits a dispute' do
      dispute = session.Dispute.new(id: 'dis_1', object: 'dispute', status: 'open')

      expect_request('PUT', '/disputes/dis_1', { id: 'dis_1', object: 'dispute', status: 'forfeited' }) do |request|
        expect(JSON.parse(request.body)).to eq({ 'status' => 'forfeited' })
      end

      expect(dispute.update(status: 'forfeited').status).to eq('forfeited')
    end

    it 'responds to a dispute with an inline attachment' do
      attachment = { file: { filename: 'receipt.pdf', data_uri: 'data:application/pdf;base64,JVBERi0xLjQK' } }

      expect_request('POST', '/dispute_responses', {
        id: 'dr_1', object: 'dispute_response', dispute_id: 'dis_1',
        attachments: [{ id: 'f_1', object: 'dispute_attachment', filename: 'receipt.pdf' }],
      }) do |request|
        body = JSON.parse(request.body)
        expect(body['dispute_id']).to eq('dis_1')
        expect(body['attachments'][0]['file']['data_uri']).to start_with('data:application/pdf;base64,')
      end

      response = session.DisputeResponse.create(dispute_id: 'dis_1', attachments: [attachment])

      expect(response).to be_a(Payload::DisputeResponse)
      expect(response.attachments[0]['filename']).to eq('receipt.pdf')
    end
  end

  describe 'API', if: ENV['TEST_SECRET_KEY'] do
    it 'lists disputes' do
      expect(session.Dispute.limit(1).all).to be_an(Array)
    end

    it 'raises error for dispute not found' do
      expect { session.Dispute.get('invalid') }.to raise_error(Payload::NotFound)
    end
  end
end
