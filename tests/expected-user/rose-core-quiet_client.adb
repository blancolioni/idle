with Rose.Command_Line.Launch_Client;

package body Rose.Core.Quiet_Client is

   ----------
   -- Call --
   ----------

   procedure Call
     (Endpoint      : Rose.Capabilities.Capability;
      Handle_Signal : Rose.Capabilities.Capability;
      Name          : String)
   is
      Launch_Call : Rose.Command_Line.Launch_Client.Launch_Call;
   begin
      Rose.Command_Line.Launch_Client.Start (Launch_Call, Endpoint);
      Rose.Command_Line.Launch_Client.Cap_Argument
        (Launch_Call,
         "Handle_Signal",
         Handle_Signal);
      Rose.Command_Line.Launch_Client.String_Argument
        (Launch_Call,
         "Name",
         Name);
      Rose.Command_Line.Launch_Client.Invoke (Launch_Call);
   end Call;

end Rose.Core.Quiet_Client;
