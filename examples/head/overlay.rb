#!/usr/bin/ruby
require File.expand_path(File.dirname(__FILE__) + '/../../lib/ruby/riddl/server')

class Overlay < Riddl::Implementation
  def response
    Riddl::Parameter::Complex.new("overlay","text/html","<p>from overlay</p>")
  end
end

Riddl::Server.new(File.dirname(__FILE__) + '/overlay.xml', :port => 9012) do
  on resource do
    run Overlay if get
    run Overlay if head
  end
end.loop!
