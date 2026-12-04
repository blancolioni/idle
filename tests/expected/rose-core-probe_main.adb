with Rose.Command_Line.Launch;
with Rose.Core.Probe;
with Rose.Core.Probe_Metadata;
with Rose.Interfaces.Stream_Writer.Client;
pragma Unreferenced (Rose.Core.Probe_Metadata);

procedure Rose.Core.Probe_Main is
   Call     : Rose.Command_Line.Launch.Launch_Call;
   Time_Log : Rose.Interfaces.Stream_Writer.Client.Stream_Writer_Client;
   Port_Log : Rose.Interfaces.Stream_Writer.Client.Stream_Writer_Client;
begin
   Rose.Command_Line.Launch.Declare_Cap (Call, "Time_Log", 0);
   Rose.Command_Line.Launch.Declare_Cap (Call, "Port_Log", 1);
   Rose.Command_Line.Launch.Declare_Cap (Call, "Standard_Output", 2);
   Rose.Command_Line.Launch.Declare_Cap (Call, "Standard_Error", 3);
   Rose.Command_Line.Launch.Receive (Call);
   Rose.Command_Line.Launch.Use_Role (Call, "Time_Log", 0);
   Rose.Interfaces.Stream_Writer.Client.Open
     (Time_Log,
      Rose.Command_Line.Launch.Cap_Argument (Call, 0));
   Rose.Command_Line.Launch.Use_Role (Call, "Port_Log", 1);
   Rose.Interfaces.Stream_Writer.Client.Open
     (Port_Log,
      Rose.Command_Line.Launch.Cap_Argument (Call, 1));
   Rose.Command_Line.Launch.Use_Role (Call, "Standard_Output", 2);
   Rose.Command_Line.Launch.Use_Role (Call, "Standard_Error", 3);
   Rose.Command_Line.Launch.Set_Command_Line ("Rose.Core.Probe");
   Rose.Core.Probe (Time_Log => Time_Log, Port_Log => Port_Log);
   Rose.Command_Line.Launch.Complete (Call);
end Rose.Core.Probe_Main;
