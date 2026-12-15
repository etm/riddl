require File.expand_path(File.dirname(__FILE__) + '/../client')

module Riddl
  module Utils
    module Description

      class RDR < Riddl::Implementation
        def response
          @headers << Riddl::Header.new("RIDDL_DESCRIPTION", 'oh my, a riddl description')
          return Riddl::Parameter::Complex.new("riddl-description","text/xml",@a[0])
        end
      end

      class Call < Riddl::Implementation
        # derived from the body when a response is sent
        BODY_HEADERS = {
          "CONTENT_TYPE"        => "Content-Type",
          "CONTENT_DISPOSITION" => "Content-Disposition",
          "CONTENT_ID"          => "Content-ID",
          "CONTENT_LENGTH"      => "Content-Length",
          "RIDDL_TYPE"          => "RIDDL-TYPE"
        }.freeze

        def response
          client = Riddl::Client.new @a[3]

          path = client.resource "/" + @a[4]
          @status, result, headers = if @a[0].nil?
            path.request @m => [ Riddl::Header.new("RIDDL_DECLARATION_RESOURCE", @a[2]), Riddl::Header.new("RIDDL-DECLARATION-PATH", @a[1]) ] + @h.map{|a,b| Riddl::Header.new(a,b)} + @p
          else 
            # what describes the body of the previous response must not become part of the request, the next server would wait for a body
            hs = @a[0].headers.reject{|a,_| BODY_HEADERS.has_key?(a.upcase.gsub(/-/,'_')) }
            path.request @m => [ Riddl::Header.new("RIDDL_DECLARATION_RESOURCE", @a[2]), Riddl::Header.new("RIDDL-DECLARATION-PATH", @a[1]) ] + hs.map{|a,b| Riddl::Header.new(a,b)} + @a[0].response
          end
          headers.each do |k,v|
            if BODY_HEADERS.has_key?(k)
              @headers << Riddl::Header.new(BODY_HEADERS[k],v) if @m == 'head' # no body to derive them from
            else
              @headers << Riddl::Header.new(k,v) unless ["CONNECTION", "SERVER"].include?(k)
            end
          end
          result
        end
      end
      
    end
  end
end
