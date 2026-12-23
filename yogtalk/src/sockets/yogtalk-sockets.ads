-- TODO: eliminate Channel entirely. We'll just work on SEAs only, so there is less confusion.
-- This doesn't mean Connection can be duplicated, though.

with GNAT.Sockets; use GNAT.Sockets;
with Ada.Streams; use Ada.Streams;
private with Ada.Finalization;

package Yogtalk.Sockets
is
	pragma SPARK_Mode(On);
	-- TODO:
	-- RFC 6120 3.2.1 states that an SRV Lookup is preferred, but not required.
	-- As such, we'll work with 3.2.2 first, and just do a direct connection with A / AAAA.

	pragma Elaborate_Body;
	type Connection is tagged limited private;
	--function Is_Connected (Conn : Connection) return Boolean;

	-- 3.2.2
	function Connect_To_Server (Hostname : String; Port : Port_Type := 5222) return Connection;

	--procedure Send (Conn : Connection; Data : in Stream_Element_Array) is
    --    (Stream_Element_Array'Write(Conn.Channel, Data)) with Pre'Class => Is_Connected (Conn);


	--procedure Receive (Conn : Connection; Data : out Stream_Element_Array)
	--	with Pre'Class => Is_Connected (Conn);
	--  Read plaintext, pre-STARTTLS bytes off the wire.
	--
	--  NOTE: this is a whole-buffer read. GNAT's socket stream loops over
	--  recv (2) until all of Data has arrived or the peer closes, so it does not
	--  return early on a stanza that has only partly been delivered -- and on an
	--  idle connection it does not return at all. Use Receive_Partial for
	--  anything that reads a stream incrementally.

    --  STUB
	--  procedure Receive_To_Text (Conn : Connection; Data : out Stream_Element_Array)
	--	    with Pre'Class => Is_Connected (Conn);
	--  Same as Receive, for the bytes that have already been decrypted, i.e.
	--  everything after STARTTLS. Identical to Receive until the TLS layer is
	--  wired up, at which point this becomes the entry point the XML stream
	--  reads from and Receive stays the one used for the plaintext handshake.
	--  Same whole-buffer caveat as Receive.

	procedure Receive_Partial
	  (Conn : Connection;
	   Data : out Stream_Element_Array;
	   Last : out Stream_Element_Offset)
		with Pre'Class => Is_Connected (Handle(Conn));
	--  Receive whatever has arrived so far, without waiting for Data to fill:
	--  returns as soon as at least one byte is available. Last is the index of
	--  the last element filled, or Data'First - 1 when the peer has closed its
	--  side with nothing pending, which is not an error.
	--
	--  This is the primitive a streaming reader needs, since a
	--  character-at-a-time reader must not block on a stanza that has not
	--  fully arrived.

    -- CAUTION: DO NOT REUSE HANDLES FOR RECONNECTIONS!
    -- Q: Why not pass Connection directly as an access type to XML handlers?
    --
    -- A: While this would be ideal, the Connection object is held in a caller's
    -- local scope, while the XML subprograms are held in a library.
    -- Unfortunately, this leads to the potential for the library to store the
    -- handle longer than the calling scope (pointer accessibility rules).
    -- It may be worth investigating whether we could circumvent these rules;
    -- we're using a pass-by-value handle like how XMLAda's examples do as a stopgap.

	type Stream_Handle is tagged private;

	function Handle (Conn : Connection'Class) return Stream_Handle;
	--  Snapshot the stream Conn names. The handle keeps referring to the same
	--  socket until that socket is closed; it never closes it, and closing a
	--  handle closes nothing.

	function Is_Connected (H : Stream_Handle) return Boolean;
	--  True while the handle's socket is open.

	procedure Receive_Partial
	  (H : Stream_Handle;
	   Data : out Stream_Element_Array;
	   Last : out Stream_Element_Offset)
		with Pre'Class => Is_Connected (H);
	--  Receive_Partial for a handle: same contract as the Connection
	--  version, reading through the snapshotted descriptor.

    -- Q: What's the difference between Client and Channel?
    -- A: Client is an OS socket, while Channel is an Ada stream type.

    function To_C (H : Stream_Handle) return Integer;
private
	pragma SPARK_Mode(off);
	type Connection is new Ada.Finalization.Limited_Controlled with record
		--Channel : Stream_Access := null;
		Client : Socket_Type := No_Socket;
	end record;

	type Stream_Handle is tagged record
		Client : Socket_Type := No_Socket;
	end record;

	procedure Disconnect (Conn : in out Connection)
		with Post'Class => not Is_Connected (Handle(Conn));

	overriding procedure Initialize (Conn : in out Connection);
	overriding procedure Finalize (Conn : in out Connection);
	--function Is_Connected (Conn : Connection) return Boolean is
	--	(Conn.Client /= No_Socket and then Conn.Channel /= null);
	function Is_Connected (H : Stream_Handle) return Boolean is
		(H.Client /= No_Socket);
	function To_C (H : Stream_Handle) return Integer is
        (GNAT.Sockets.To_C(H.Client));

end Yogtalk.Sockets;
