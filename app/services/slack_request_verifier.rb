require "openssl"

class SlackRequestVerifier
  def initialize(signing_secret:)
    @signing_secret = signing_secret
  end

  def verify(request)
    timestamp = request.headers["X-Slack-Request-Timestamp"]
    signature = request.headers["X-Slack-Signature"]

    return false if timestamp.nil? || signature.nil?

    if Time.now.to_i - timestamp.to_i > 60 * 5
      return false
    end

    request.body.rewind
    body = request.body.read
    request.body.rewind

    base = "v0:#{timestamp}:#{body}"
    computed = "v0=#{OpenSSL::HMAC.hexdigest("SHA256", @signing_secret, base)}"
    secure_compare(computed, signature)
  end

  private

  def secure_compare(a, b)
    return false unless a.bytesize == b.bytesize
    l = a.unpack("C*")
    r = b.unpack("C*")
    result = 0
    l.zip(r) { |x, y| result |= x ^ y }
    result.zero?
  end
end
