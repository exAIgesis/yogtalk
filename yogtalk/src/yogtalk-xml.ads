with Ada.Streams; use Ada.Streams;
with Input_Sources;	use Input_Sources;
with Unicode;
with Yogtalk.Sockets;

package Yogtalk.XML with SPARK_Mode => Off is

   --  An XML/Ada Input_Source for the byte stream of an XMPP connection.
   --
   --  XML/Ada reads a document one Unicode character at a time, and expects
   --  each Next_Char to return exactly one character, waiting for it if need
   --  be. Over a socket that is the awkward case: stanzas arrive in chunks
   --  whose boundaries carry no meaning, and on an idle connection no bytes at
   --  all may be waiting, so the reader has to block for the next byte instead
   --  of reporting end of input.
   --
   --  What separates "bytes from a connection" from "bytes from the TLS session
   --  that will carry the same stream after STARTTLS" is only where the bytes
   --  come from, so the reader is generic over that: how bytes are read, and
   --  how "still connected" is decided. TCP is instantiated below; a TLS reader
   --  is the same instantiation with a different Read_Bytes.

   BUFSIZ : constant := 4096;
   --  How many bytes to ask Read_Bytes for at a time. XMPP stanzas are small,
   --  but a reader that asked for one byte per system call would spend the
   --  life of the connection in recv (2).

   generic

      type Source is tagged private;

      --  Where the bytes come from: a non-owning, copyable snapshot of the
      --  stream -- today a Yogtalk.Sockets.Stream_Handle holding the socket
      --  descriptor, later the wolfSSL session handle.
      --
      --  Deliberately not limited, and deliberately not held by access: the
      --  reader stores its source BY VALUE, the way XML/Ada's own
      --  Socket_Input stores a Socket_Type. A stored access to a
      --  caller-owned object would drag in Ada's accessibility rules, which
      --  a borrowed reference from a procedure-local object always violates;
      --  a by-value copy of a non-owning handle has no such problem, and
      --  copying the handle neither duplicates nor owns the stream.

      with function Is_Connected (From : Source) return Boolean;
      --  True while the stream can still be read. Open refuses a source that
      --  is not connected, rather than letting the first read fail obscurely:
      --  Connect_To_Server reports a failed connect by handing back a
      --  disconnected Connection, so without this check the caller has no way
      --  to tell a live stream from a dead one.

      with procedure Read_Bytes
        (From   : in out Source;
         Buffer : out Stream_Element_Array;
         Last   : out Stream_Element_Offset);
      --  Fill Buffer with the bytes that have arrived so far, and set Last to
      --  the index of the last one, or to Buffer'First - 1 when the peer has
      --  closed its side with nothing pending. The latter is not an error.
      --
      --  Read_Bytes must not wait for all of Buffer. A reader that blocked
      --  until BUFSIZ bytes had arrived would never return on an idle
      --  connection, and GNAT's socket stream does exactly that (see the
      --  comment on Yogtalk.Sockets.Receive): hence the indirection.

   package SEA_Input_Generic is

      type SEA_Input is new Input_Source with private;
      type SEA_Input_Access is access all SEA_Input'Class;

      --  An XML/Ada input source reading stream elements from Source.

      Not_Connected : exception;
      --  Raised by Open when the source is not connected.

      No_More_Data : exception;
      --  Raised by Next_Char when the stream has ended and a character is
      --  asked for anyway. Eof is meant to be checked first; this exists so
      --  that a caller ignoring it gets a clear failure instead of a read that
      --  spins forever on a closed connection.

      procedure Open
        (From      : Source;
         Input     : out SEA_Input;
         System_Id : String := "");
      --  Bind Input to a copy of From. From is a non-owning snapshot (see
      --  Source), so the copy neither duplicates nor takes ownership of the
      --  stream, and Close leaves the stream alone for whoever owns it to
      --  disconnect.
      --
      --  Raise Not_Connected if From is not connected.
      --
      --  System_Id, when not empty, is recorded as the input source's system
      --  id, which XML/Ada reports alongside parse errors. Leave it empty to
      --  set it later with Set_System_Id.

      overriding procedure Close (Input : in out SEA_Input);
      --  Terminate the reader and free the memory it allocated. The source is
      --  left open for whoever opened it to disconnect.

      overriding procedure Next_Char
        (From : in out SEA_Input;
         C    : out Unicode.Unicode_Char);
      --  Return the next character of the stream, waiting for bytes to arrive
      --  if nothing is buffered.
      --
      --  One byte is returned per call, unchanged. The build is configured for
      --  8-bit Unicode characters and XMPP streams are UTF-8, so the character
      --  handed to XML/Ada is the byte the wire carried. Set_Encoding and
      --  Set_Stream_Encoding are accepted and recorded, but not applied: a
      --  stream carrying non-ASCII text would need the Unicode.CES encoding
      --  schemes applied here instead.

      overriding function Eof (From : SEA_Input) return Boolean;
      --  True once the peer has closed its side and every buffered byte has
      --  been returned. Until then the stream is merely "nothing waiting yet",
      --  which is the distinction XML/Ada's socket reader exists to make: a
      --  document that stops mid-way is incomplete input, not invalid input.

   private

      type SEA_Input is new Input_Source with record

         Stream : Source;
         --  The stream, by value: a non-owning snapshot, copied at Open.
         --  (Named Stream, not Source, to avoid colliding with the generic
         --  formal type's name.)
         --  Default-initialized to "no socket"

         Buffer : Stream_Element_Array (1 .. BUFSIZ) := (others => 0);
         --  Bytes read but not yet returned. The buffer is part of the reader,
         --  so a reader owns no heap storage of its own and Close has nothing
         --  to leak.

         Index : Stream_Element_Offset := 1;
         --  Next element to return.

         Last : Stream_Element_Offset := 0;
         --  Index of the last element in Buffer, or Buffer'First - 1 when
         --  there are none.

         Closed : Boolean := True;
         --  True until Open, and again from Close on: a reader that was never
         --  opened reports end of input rather than reading through a null
         --  source.

      end record;

   end SEA_Input_Generic;

   --  Readers over concrete sources.

   procedure Read_TCP_Bytes
     (From   : in out Yogtalk.Sockets.Stream_Handle;
      Buffer : out Stream_Element_Array;
      Last   : out Stream_Element_Offset);
   --  Read whatever has arrived on the plain, pre-STARTTLS stream a handle
   --  names. This is the plaintext path: once TLS is wired up, the stream is
   --  read from the session by a reader of the same shape going through the
   --  session handle instead.

   --  The TCP instantiation itself lives in the child unit Yogtalk.XML.TCP,
   --  not here: a generic instance declared in this spec would be elaborated
   --  with whatever withes this spec, before this package's body -- and so
   --  before the generic's body -- has been seen, which raises Program_Error
   --  at run time. As a child unit it is compiled after the parent body, and
   --  use sites are unchanged: Yogtalk.XML.TCP.SEA_Input, TCP.Open,
   --  TCP.Close, TCP.Next_Char, TCP.Eof.

end Yogtalk.XML;
