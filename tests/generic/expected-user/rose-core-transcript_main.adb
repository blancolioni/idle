with Rose.Command_Line.Launch;
with Rose.Core.Transcript;
with Rose.Core.Transcript_Metadata;
with Rose.Interfaces.Objects;
with Rose.Interfaces.Stream_Writer.Client;
pragma Unreferenced (Rose.Core.Transcript_Metadata);

procedure Rose.Core.Transcript_Main is
   Call   : Rose.Command_Line.Launch.Launch_Call;
   Output : Rose.Interfaces.Stream_Writer.Client.Stream_Writer_Client;
begin
   begin
      Rose.Command_Line.Launch.Declare_Cap (Call, "Output", 0);
      Rose.Command_Line.Launch.Receive (Call);
      Rose.Interfaces.Stream_Writer.Client.Open
        (Output,
         Rose.Command_Line.Launch.Cap_Argument (Call, 0));
      Rose.Command_Line.Launch.Set_Command_Line ("Rose.Core.Transcript");
      Rose.Core.Transcript (Output => Output);
      Rose.Command_Line.Launch.Complete (Call);
   exception
      when Rose.Interfaces.Objects.Interrupted =>
         Rose.Command_Line.Launch.Fail (Call, "interrupted");
   end;
end Rose.Core.Transcript_Main;
