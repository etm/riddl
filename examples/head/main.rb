#!/usr/bin/ruby
require File.expand_path(File.dirname(__FILE__) + '/../../lib/ruby/riddl/server')

class Content < Riddl::Implementation
  def response
    Riddl::Parameter::Complex.new("content","text/xml","<content>from main</content>")
  end
end

Riddl::Server.new(File.dirname(__FILE__) + '/main.xml', :port => 9011) do
  on resource do
    run Content if get
    run Content if head
    on resource 'layered' do
      run Content if get
      run Content if head
    end
  end
end.loop!
