with Rose.Command_Line.Launch_Client;

package body Rose.Core.Front_Client is

   ----------
   -- Call --
   ----------

   procedure Call
     (Endpoint         : Rose.Capabilities.Capability;
      Target           : Rose.Capabilities.Capability;
      Target_Interrupt : Rose.Capabilities.Capability :=
        Rose.Capabilities.Null_Capability;
      Home             : Rose.Capabilities.Capability)
   is
      Launch_Call : Rose.Command_Line.Launch_Client.Launch_Call;
   begin
      Rose.Command_Line.Launch_Client.Start (Launch_Call, Endpoint);
      Rose.Command_Line.Launch_Client.Cap_Argument
        (Launch_Call,
         "Target",
         Target);
      Rose.Command_Line.Launch_Client.Optional_Cap_Argument
        (Launch_Call,
         "Target'Interrupt",
         Target_Interrupt);
      Rose.Command_Line.Launch_Client.Cap_Argument (Launch_Call, "Home", Home);
      Rose.Command_Line.Launch_Client.Invoke (Launch_Call);
   end Call;

end Rose.Core.Front_Client;
