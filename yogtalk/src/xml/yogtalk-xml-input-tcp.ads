with Yogtalk.Sockets;

--  The reader for an XMPP stream carried over plain TCP: SEA_Input_Generic
--  instantiated over Yogtalk.Sockets.Stream_Handle, the non-owning snapshot
--  of a Connection's socket.
--
--  This is a child unit rather than an instance declared in Yogtalk.XML's
--  spec so that the generic's body (in yogtalk-xml.adb) has been compiled
--  before the instance is elaborated; an instance in the parent spec would
--  raise Program_Error at run time. Use it as Yogtalk.XML.TCP.SEA_Input,
--  Yogtalk.XML.TCP.Open, Yogtalk.XML.TCP.Next_Char, Yogtalk.XML.TCP.Eof,
--  Yogtalk.XML.TCP.Close.

package Yogtalk.XML.Input.TCP is new Yogtalk.XML.Input.SEA_Input_Generic
  (Source       => Yogtalk.Sockets.Stream_Handle,
   Is_Connected => Yogtalk.Sockets.Is_Connected,
   Read_Bytes   => Yogtalk.XML.Input.Read_TCP_Bytes);
--  Is_Connected is overloaded on Connection and Stream_Handle; the formal's
--  profile (Source => Stream_Handle) selects the handle version.
