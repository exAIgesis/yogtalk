with Sax.Readers; use Sax.Readers;
with Input_Sources; use Input_Sources;

package Yogtalk.XML with SPARK_Mode => On is
	-- Implement xmlada input_sources.ads for a generic Stream_Element_Array
	type SEA_Input is new Input_Source with private;
	type SEA_Input_Access is access all SEA_Input'Class;

	procedure foo;
private
	type SEA_Input is new Input_Source with record
		Index : Natural;
	end record;
end Yogtalk.XML;
