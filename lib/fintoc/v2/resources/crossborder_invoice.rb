module Fintoc
  module V2
    class CrossborderInvoice
      attr_reader :id, :filename, :byte_size, :page_count

      def initialize(id:, filename: nil, byte_size: nil, page_count: nil, **)
        @id = id
        @filename = filename
        @byte_size = byte_size
        @page_count = page_count
      end

      def to_s
        "Crossborder invoice (#{@id}) - #{@filename}"
      end
    end
  end
end
