with Rose.Command_Line.Launch;
with Rose.Core.Front;
with Rose.Core.Front_Metadata;
with Rose.Interfaces.Directory.Client;
with Rose.Interfaces.Objects;
pragma Unreferenced (Rose.Core.Front_Metadata);

procedure Rose.Core.Front_Main is
   Call   : Rose.Command_Line.Launch.Launch_Call;
   Target : Rose.Interfaces.Directory.Client.Directory_Client;
   Home   : Rose.Interfaces.Directory.Client.Directory_Client;
begin
   begin
      Rose.Command_Line.Launch.Declare_Cap (Call, "Target", 0, True);
      Rose.Command_Line.Launch.Declare_Cap (Call, "Target'Interrupt", 1);
      Rose.Command_Line.Launch.Declare_Cap (Call, "Home", 2, True);
      Rose.Command_Line.Launch.Receive (Call);
      Rose.Interfaces.Directory.Client.Open
        (Target,
         Rose.Command_Line.Launch.Cap_Argument (Call, 0));
      Rose.Interfaces.Directory.Client.Open
        (Home,
         Rose.Command_Line.Launch.Cap_Argument (Call, 2));
      Rose.Command_Line.Launch.Set_Command_Line ("Rose.Core.Front");
      Rose.Core.Front
        (Target => Target,
         Target_Interrupt => Rose.Command_Line.Launch.Cap_Argument (Call, 1),
         Home => Home);
      Rose.Command_Line.Launch.Complete (Call);
   exception
      when Rose.Interfaces.Objects.Interrupted =>
         Rose.Command_Line.Launch.Fail (Call, "interrupted");
   end;
end Rose.Core.Front_Main;
