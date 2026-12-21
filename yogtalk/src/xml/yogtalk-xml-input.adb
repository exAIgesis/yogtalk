with Unicode.CES.Utf8;	use Unicode.CES.Utf8;

package body Yogtalk.XML.Input with SPARK_Mode => Off is

   package body SEA_Input_Generic is

      procedure Refill (From : in out SEA_Input) is
         Received : Stream_Element_Offset;

      begin
         --  Keep the bytes not yet handed out at the front of the buffer:
         --  Read_Bytes may deliver only part of what is pending, and bytes must
         --  not be dropped just because they arrived behind characters that
         --  have already been returned.

         if From.Index <= From.Last
           and then From.Index > From.Buffer'First
         then
            for J in From.Index .. From.Last loop
               From.Buffer (J - From.Index + From.Buffer'First) :=
                 From.Buffer (J);
            end loop;
         end if;

         From.Index := From.Buffer'First;
         From.Last  := From.Buffer'First - 1;

         Read_Bytes (From.Stream, From.Buffer, Received);

         if Received < From.Buffer'First then
            --  Nothing arrived: the peer closed its side. Remember it, so that
            --  Eof can report end of input, and so that a caller asking for
            --  another character anyway gets No_More_Data instead of a read
            --  that spins forever on a closed connection.
            From.Closed := True;

         else
            From.Last := Received;
         end if;
      end Refill;

      procedure Open
        (From      : Source;
         Input     : out SEA_Input;
         System_Id : String := "")
      is
      begin
         if not Is_Connected (From) then
            raise Not_Connected with
              "input source opened on a source that is not connected";
         end if;

         --  A copy of a non-owning snapshot. No access value is created, so
         --  no accessibility rules apply; the stream itself stays wherever
         --  its owner keeps it.
         Input.Stream := From;
         Input.Index  := Input.Buffer'First;
         Input.Last   := Input.Buffer'First - 1;
         Input.Closed := False;

         --  Record the encoding the wire actually uses. Next_Char returns the
         --  bytes unchanged, so nothing decodes with it yet, but Get_Encoding
         --  should not report something other than what the peer is sending.
         Set_Encoding (Input, Utf8_Encoding);

         if System_Id'Length > 0 then
            Set_System_Id (Input_Source (Input), System_Id);
         end if;
      end Open;

      procedure Close (Input : in out SEA_Input) is
      begin
         --  Free the identifiers recorded by Set_System_Id and Set_Public_Id.
         --  The source is a by-value, non-owning snapshot: there is nothing
         --  to release, and the stream it names is left open for its owner.
         Input_Sources.Close (Input_Source (Input));

         Input.Index  := Input.Buffer'First;
         Input.Last   := Input.Buffer'First - 1;
         Input.Closed := True;
      end Close;

      procedure Next_Char
        (From : in out SEA_Input;
         C    : out Unicode.Unicode_Char)
      is
      begin
         loop
            if From.Index <= From.Last then
               --  One byte per call, as-is: see Next_Char in the spec.
               C := Unicode.Unicode_Char'Val
                 (Natural (From.Buffer (From.Index)));
               From.Index := From.Index + 1;
               return;
            end if;

            if From.Closed then
               raise No_More_Data with "no characters left to read";
            end if;

            Refill (From);
         end loop;
      end Next_Char;

      function Eof (From : SEA_Input) return Boolean is
      begin
         --  An empty buffer is not end of input while the peer can still send:
         --  the next stanza may simply not have arrived yet.
         return From.Closed and then From.Index > From.Last;
      end Eof;

   end SEA_Input_Generic;

   procedure Read_TCP_Bytes
     (From   : in out Yogtalk.Sockets.Stream_Handle;
      Buffer : out Stream_Element_Array;
      Last   : out Stream_Element_Offset)
   is
   begin
      --  Plaintext, pre-STARTTLS. The post-TLS reader will be the same shape,
      --  reading the decrypted bytes out of the session instead.
      Yogtalk.Sockets.Receive_Partial (From, Buffer, Last);
   end Read_TCP_Bytes;

end Yogtalk.XML.Input;
