with Replace_Server;
with Replace_Server.State;
with Rose.Capabilities;
with Rose.Command_Line.Launch;
with Rose.Core.Replace;
with Rose.Core.Replace_Metadata;
with Rose.Interfaces.Constructor.Client;
with Rose.Interfaces.Objects;
with Rose.Replacement;
with Rose.System_Calls;
pragma Unreferenced (Rose.Core.Replace_Metadata);

procedure Rose.Core.Replace_Main is
   Call            : Rose.Command_Line.Launch.Launch_Call;
   Cap_Set_Service : Rose.Interfaces.Constructor.Client.Constructor_Client;
   Result          : Rose.Capabilities.Capability;
   Given           : Rose.Replacement.Named_Caps;
   Restore_Caps    : Rose.Replacement.Named_Caps;
begin
   begin
      Rose.Command_Line.Launch.Declare_Cap (Call, "Previous", 2);
      Rose.Command_Line.Launch.Declare_Cap (Call, "Saved", 3);
      Rose.Command_Line.Launch.Declare_Cap (Call, "Create_Endpoint", 0);
      Rose.Command_Line.Launch.Declare_Cap (Call, "Cap_Set_Service", 1);
      Rose.Command_Line.Launch.Receive (Call);
      Given.Add
        ("Create_Endpoint",
         Rose.Command_Line.Launch.Cap_Argument (Call, 0));
      Given.Add
        ("Cap_Set_Service",
         Rose.Command_Line.Launch.Cap_Argument (Call, 1));
      Restore_Caps :=
        Rose.Replacement.Arguments
          (Rose.Command_Line.Launch.Cap_Argument (Call, 2),
           Given);
      Rose.Command_Line.Launch.Use_Role (Call, "Create_Endpoint", 0);
      Rose.Command_Line.Launch.Use_Role (Call, "Cap_Set_Service", 1);
      Rose.Interfaces.Constructor.Client.Open
        (Cap_Set_Service,
         Restore_Caps.Cap ("Cap_Set_Service"));
      Rose.System_Calls.Use_Capabilities
        (Create_Endpoint => Restore_Caps.Cap ("Create_Endpoint"));
      Rose.Replacement.Start
        (Rose.Command_Line.Launch.Cap_Argument (Call, 2),
         Rose.Command_Line.Launch.Cap_Argument (Call, 3),
         Restore_Caps,
         Replace_Server.State.Read_State'Access);
      Rose.Command_Line.Launch.Set_Command_Line ("Rose.Core.Replace");
      Rose.Core.Replace (Cap_Set_Service => Cap_Set_Service, Result => Result);
      Rose.Command_Line.Launch.Cap_Result (Call, 0, Result);
      Rose.Command_Line.Launch.Complete (Call);
   exception
      when Rose.Interfaces.Objects.Interrupted =>
         Rose.Command_Line.Launch.Fail (Call, "interrupted");
         return;
   end;
   Replace_Server.Start;
end Rose.Core.Replace_Main;
