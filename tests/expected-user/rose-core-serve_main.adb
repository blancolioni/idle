with Rose.Capabilities;
with Rose.Command_Line.Launch;
with Rose.Core.Serve;
with Rose.Core.Serve_Metadata;
with Rose.Interfaces.Directory.Client;
with Rose.Interfaces.Objects;
with Rose.System_Calls;
with Serve_Server;
pragma Unreferenced (Rose.Core.Serve_Metadata);

procedure Rose.Core.Serve_Main is
   Call   : Rose.Command_Line.Launch.Launch_Call;
   Home   : Rose.Interfaces.Directory.Client.Directory_Client;
   Result : Rose.Capabilities.Capability;
begin
   begin
      Rose.Command_Line.Launch.Declare_Cap (Call, "Create_Endpoint", 0);
      Rose.Command_Line.Launch.Declare_String (Call, "Name", 1);
      Rose.Command_Line.Launch.Declare_Cap (Call, "Home", 1, True);
      Rose.Command_Line.Launch.Receive (Call);
      Rose.Command_Line.Launch.Use_Role (Call, "Create_Endpoint", 0);
      Rose.Interfaces.Directory.Client.Open
        (Home,
         Rose.Command_Line.Launch.Cap_Argument (Call, 1));
      Rose.System_Calls.Use_Capabilities
        (Create_Endpoint => Rose.Command_Line.Launch.Cap_Argument (Call, 0));
      Rose.Command_Line.Launch.Set_Command_Line ("Rose.Core.Serve");
      Rose.Core.Serve
        (Name => Rose.Command_Line.Launch.String_Argument (Call, 1),
         Home => Home,
         Result => Result);
      Rose.Command_Line.Launch.Cap_Result (Call, 0, Result);
      Rose.Command_Line.Launch.Complete (Call);
   exception
      when Rose.Interfaces.Objects.Interrupted =>
         Rose.Command_Line.Launch.Fail (Call, "interrupted");
         return;
   end;
   Serve_Server.Start;
end Rose.Core.Serve_Main;
