module Riddl
  module Handlers
    class XMLSchema < Riddl::Handlers::Implementation
      MAX_SCHEMAS = 500 # clients may see any number of descriptions, so don't grow forever
      XSD_TO_RNG = File.join(Gem.loaded_specs['xml-smart'].full_gem_path,'lib','xml','XSDtoRNG.xsl')
      @schemas = {}

      def self::schema(hinfo)
        @schemas[hinfo] || begin
          xsd = XML::Smart.string(hinfo)
          doc = xsd.instance_variable_get(:@dom)
          unless xsd.root.namespaces.has_ns?("http://relaxng.org/ns/structure/1.0")
            doc = Nokogiri::XSLT.parse(File.read(XSD_TO_RNG)).transform(doc)
          end
          @schemas.clear if @schemas.length >= MAX_SCHEMAS
          @schemas[hinfo] = Nokogiri::XML::RelaxNG.from_document(doc)
        end
      end

      def self::handle(what,hinfo)
        w = if what.class == Riddl::Parameter::Tempfile || what.class == File
          XML::Smart.open_unprotected(what)
        else  
          XML::Smart.string(what)
        end  
        schema(hinfo).valid?(w.instance_variable_get(:@dom)) rescue false
      end
    end
  end  
end  

Riddl::Handlers::add("http://riddl.org/ns/handlers/xmlschema",Riddl::Handlers::XMLSchema)
