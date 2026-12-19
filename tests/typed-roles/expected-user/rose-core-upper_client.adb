with Rose.Command_Line.Launch_Client;

package body Rose.Core.Upper_Client is

   ----------
   -- Call --
   ----------

   procedure Call
     (Endpoint        : Rose.Capabilities.Capability;
      Standard_Input  : Rose.Capabilities.Capability;
      Standard_Output : Rose.Capabilities.Capability;
      Standard_Error  : Rose.Capabilities.Capability)
   is
      Launch_Call : Rose.Command_Line.Launch_Client.Launch_Call;
   begin
      Rose.Command_Line.Launch_Client.Start (Launch_Call, Endpoint);
      Rose.Command_Line.Launch_Client.Cap_Argument
        (Launch_Call,
         "Standard_Input",
         Standard_Input);
      Rose.Command_Line.Launch_Client.Cap_Argument
        (Launch_Call,
         "Standard_Output",
         Standard_Output);
      Rose.Command_Line.Launch_Client.Cap_Argument
        (Launch_Call,
         "Standard_Error",
         Standard_Error);
      Rose.Command_Line.Launch_Client.Invoke (Launch_Call);
   end Call;

end Rose.Core.Upper_Client;
