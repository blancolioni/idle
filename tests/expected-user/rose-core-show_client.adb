with Rose.Command_Line.Launch_Client;

package body Rose.Core.Show_Client is

   ----------
   -- Call --
   ----------

   procedure Call
     (Endpoint        : Rose.Capabilities.Capability;
      Standard_Output : Rose.Capabilities.Capability;
      Logging         : Rose.Capabilities.Capability;
      Delete_Cap      : Rose.Capabilities.Capability;
      Source          : Rose.Capabilities.Capability;
      Count           : out Natural;
      Input           : Rose.Capabilities.Capability;
      Before          : Rose.Capabilities.Capability)
   is
      Launch_Call : Rose.Command_Line.Launch_Client.Launch_Call;
   begin
      Rose.Command_Line.Launch_Client.Start (Launch_Call, Endpoint);
      Rose.Command_Line.Launch_Client.Cap_Argument
        (Launch_Call,
         "Standard_Output",
         Standard_Output);
      Rose.Command_Line.Launch_Client.Cap_Argument
        (Launch_Call,
         "Logging",
         Logging);
      Rose.Command_Line.Launch_Client.Cap_Argument
        (Launch_Call,
         "Delete_Cap",
         Delete_Cap);
      Rose.Command_Line.Launch_Client.Cap_Argument
        (Launch_Call,
         "Source",
         Source);
      Rose.Command_Line.Launch_Client.Cap_Argument
        (Launch_Call,
         "Input",
         Input);
      Rose.Command_Line.Launch_Client.Cap_Argument
        (Launch_Call,
         "Before",
         Before);
      Rose.Command_Line.Launch_Client.Invoke (Launch_Call);
      Count := Rose.Command_Line.Launch_Client.Natural_Result (Launch_Call, 1);
   end Call;

end Rose.Core.Show_Client;
