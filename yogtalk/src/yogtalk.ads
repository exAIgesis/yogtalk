with Interfaces.C; use Interfaces.C;
with Interfaces.C.Strings; use Interfaces.C.Strings;

package Yogtalk with SPARK_Mode => On is
    -- Will return only on failure/termination.
	procedure BeginXMPPSession (hostname : in chars_ptr; port : in unsigned)
	    with Export => True, Convention => C, External_Name => "BeginXMPPSession";

end Yogtalk;
