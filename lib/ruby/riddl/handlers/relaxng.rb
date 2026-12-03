module Riddl
  module Handlers
    class RelaxNG < Riddl::Handlers::Implementation
      MAX_SCHEMAS = 500 # clients may see any number of descriptions, so don't grow forever
      @schemas = {}

      def self::schema(hinfo)
        @schemas[hinfo] || begin
          rng = XML::Smart.string("<payload>" + hinfo + "</payload>")
          rng.register_namespace 'r', 'http://relaxng.org/ns/structure/1.0'
          doc = rng.find("//r:grammar|//r:element").first.to_doc
          @schemas.clear if @schemas.length >= MAX_SCHEMAS
          @schemas[hinfo] = Nokogiri::XML::RelaxNG.from_document(doc.instance_variable_get(:@dom))
        end
      end

      def self::handle(what,hinfo)
        begin
          w = if what.class == Riddl::Parameter::Tempfile || what.class == File
            XML::Smart.open_unprotected(what)
          else
            XML::Smart.string(what)
          end
          schema(hinfo).valid?(w.instance_variable_get(:@dom)) rescue false
        rescue
          puts 'The XML sent to the server is b0rked/>'
          false
        end
      end
    end
  end
end

Riddl::Handlers::add("http://riddl.org/ns/handlers/relaxng",Riddl::Handlers::RelaxNG)
