with Rose.Command_Line.Launch;
with Rose.Core.Quiet;
with Rose.Core.Quiet_Metadata;
with Rose.Interfaces.Objects;
with Rose.Signals;
with Rose.System_Calls;
pragma Unreferenced (Rose.Core.Quiet_Metadata);

procedure Rose.Core.Quiet_Main is
   Call : Rose.Command_Line.Launch.Launch_Call;
begin
   begin
      Rose.Command_Line.Launch.Declare_Cap (Call, "Handle_Signal", 0);
      Rose.Command_Line.Launch.Declare_String (Call, "Name", 1);
      Rose.Command_Line.Launch.Receive (Call);
      Rose.Command_Line.Launch.Use_Role (Call, "Handle_Signal", 0);
      Rose.System_Calls.Use_Capabilities
        (Handle_Signal => Rose.Command_Line.Launch.Cap_Argument (Call, 0));
      if Rose.System_Calls.Ignore_Named_Signal (Rose.Signals.Interrupt_Signal)
      then
         null;
      end if;
      Rose.Command_Line.Launch.Set_Command_Line ("Rose.Core.Quiet");
      Rose.Core.Quiet
        (Name => Rose.Command_Line.Launch.String_Argument (Call, 1));
      Rose.Command_Line.Launch.Complete (Call);
   exception
      when Rose.Interfaces.Objects.Interrupted =>
         Rose.Command_Line.Launch.Fail (Call, "interrupted");
   end;
end Rose.Core.Quiet_Main;
