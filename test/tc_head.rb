require File.expand_path(File.dirname(__FILE__) + '/smartrunner.rb')
require File.expand_path(File.dirname(__FILE__) + '/../lib/ruby/riddl/client')
require 'socket'

class TestHead <  Minitest::Test
  include ServerCase

  SERVER = [
    TestServerInfo.new(
      File.expand_path(File.dirname(__FILE__) + '/../examples/library/server.rb'),
      File.expand_path(File.dirname(__FILE__) + '/../examples/library/description.xml')
    )
  ]
  NORUN = false

  def params
    [
      Riddl::Parameter::Simple.new("author","Mangler"),
      Riddl::Parameter::Simple.new("title","12 bottles of beer on the wall")
    ]
  end

  def raw(path,*headers)
    s = TCPSocket.new('localhost',SERVER[0].port)
    s.write((["HEAD #{path} HTTP/1.1","Host: localhost","Connection: close"] + headers).join("\r\n") + "\r\n\r\n")
    s.read.split("\r\n\r\n",2)
  ensure
    s&.close
  end

  def test_head
    # with description: parameters of the out message are not checked, as there is no body
    status, res, headers = Riddl::Client.interface(SERVER[0].url,SERVER[0].schema).resource('/books').head params
    assert_equal 200, status
    assert_equal [], res
    assert_equal 'text/xml', headers['CONTENT_TYPE']

    # without description
    ep = Riddl::Client.location(SERVER[0].url)
    status, res = ep.resource('/books').request 'head' => params
    assert_equal 200, status
    assert_equal [], res

    # only get is described
    status, res = ep.resource('/about').head
    assert_equal 501, status
    assert_equal [], res

    # nothing on the wire after the headers
    head, body = raw('/books?author=Mangler&title=Beer')
    assert_match(/\AHTTP\/1.1 200/, head)
    get = Typhoeus.get(SERVER[0].url + '/books?author=Mangler&title=Beer')
    assert_equal get.body.bytesize, head[/^Content-Length: (\d+)/i,1].to_i # what get would send
    assert_equal '', body
    head, body = raw('/books?author=Mangler&title=Beer','Accept: text/event-stream')
    assert_match(/\AHTTP\/1.1 200/, head)
    assert_equal '', body
  end

  def test_head_request_has_no_body
    sock = Riddl::Client.location('http://localhost:9001').resource('/books').simulate_head [
      Riddl::Header.new("Library",7),
      Riddl::Parameter::Complex.new("data","text/plain","secret"),
      Riddl::Parameter::Simple.new("author","Mangler")
    ]
    head, body = sock.read.split("\r\n\r\n",2)
    assert_match(/\AHEAD \/books\?author=Mangler HTTP/, head)
    assert_match(/^Library: 7/i, head)
    assert_equal '', body
  end
end

class TestHeadProxy <  Minitest::Test
  include ServerCase

  SERVER = %w{main overlay declaration}.map do |s|
    TestServerInfo.new(
      File.expand_path(File.dirname(__FILE__) + "/../examples/head/#{s}.rb"),
      File.expand_path(File.dirname(__FILE__) + "/../examples/head/#{s}.xml")
    )
  end
  NORUN = false

  def raw(method,path)
    s = TCPSocket.new('localhost',SERVER.last.port)
    s.write("#{method} #{path} HTTP/1.1\r\nHost: localhost\r\nConnection: close\r\n\r\n")
    # a content-length in the request to the next layer makes it wait for a body forever
    assert s.wait_readable(10), "#{method} #{path}: no response"
    head, body = s.read.split("\r\n\r\n",2)
    [head.lines.first.strip, head.scan(/^((?:Content|RIDDL)-[^:]+): *(.*?)\r?$/i).map{|k,v| [k.downcase,v] }.to_h, body]
  ensure
    s&.close
  end

  def test_head_proxy
    # one remote layer, two remote layers
    { '/' => 'text/xml', '/layered' => 'text/html' }.each do |path,type|
      gstatus, gheaders, gbody = raw('GET',path)
      assert_match(/ 200 /, gstatus)
      assert_equal type, gheaders['content-type']
      assert_equal gbody.bytesize.to_s, gheaders['content-length']

      hstatus, hheaders, hbody = raw('HEAD',path)
      assert_equal gstatus, hstatus
      assert_equal gheaders, hheaders
      assert_equal '', hbody

      status, res, headers = Riddl::Client.interface(SERVER.last.url,SERVER.last.schema).resource(path).head
      assert_equal 200, status
      assert_equal [], res
      assert_equal type, headers['CONTENT_TYPE']
    end
  end
end
