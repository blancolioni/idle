with Rose.Command_Line.Launch_Client;

package body Rose.Core.Since_Client is

   ----------
   -- Call --
   ----------

   procedure Call
     (Endpoint : Rose.Capabilities.Capability;
      Least    : Natural;
      Input    : Rose.Capabilities.Capability;
      Output   : Rose.Capabilities.Capability;
      T_View   : String)
   is
      Launch_Call : Rose.Command_Line.Launch_Client.Launch_Call;
   begin
      Rose.Command_Line.Launch_Client.Start (Launch_Call, Endpoint);
      Rose.Command_Line.Launch_Client.Natural_Argument
        (Launch_Call,
         "Least",
         Least);
      Rose.Command_Line.Launch_Client.Cap_Argument
        (Launch_Call,
         "Input",
         Input);
      Rose.Command_Line.Launch_Client.Cap_Argument
        (Launch_Call,
         "Output",
         Output);
      Rose.Command_Line.Launch_Client.String_Argument
        (Launch_Call,
         "T_View",
         T_View);
      Rose.Command_Line.Launch_Client.Invoke (Launch_Call);
   end Call;

end Rose.Core.Since_Client;
