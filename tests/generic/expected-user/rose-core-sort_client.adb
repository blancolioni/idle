with Rose.Command_Line.Launch_Client;

package body Rose.Core.Sort_Client is

   ----------
   -- Call --
   ----------

   procedure Call
     (Endpoint   : Rose.Capabilities.Capability;
      Key        : String;
      Input      : Rose.Capabilities.Capability;
      Output     : Rose.Capabilities.Capability;
      Descending : Boolean := False)
   is
      Launch_Call : Rose.Command_Line.Launch_Client.Launch_Call;
   begin
      Rose.Command_Line.Launch_Client.Start (Launch_Call, Endpoint);
      Rose.Command_Line.Launch_Client.Cap_Argument
        (Launch_Call,
         "Input",
         Input);
      Rose.Command_Line.Launch_Client.Cap_Argument
        (Launch_Call,
         "Output",
         Output);
      Rose.Command_Line.Launch_Client.Boolean_Argument
        (Launch_Call,
         "Descending",
         Descending);
      Rose.Command_Line.Launch_Client.String_Argument
        (Launch_Call,
         "Key",
         Key);
      Rose.Command_Line.Launch_Client.Invoke (Launch_Call);
   end Call;

end Rose.Core.Sort_Client;
