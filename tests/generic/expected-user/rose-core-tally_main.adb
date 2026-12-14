with Rose.Command_Line.Launch;
with Rose.Core.Tally;
with Rose.Core.Tally_Metadata;
with Rose.Core.Tally_Streams;
with Rose.Interfaces.Objects;
with Rose.Interfaces.Stream_Reader.Client;
with Rose.Interfaces.Stream_Writer.Client;
pragma Unreferenced (Rose.Core.Tally_Metadata);

procedure Rose.Core.Tally_Main is
   Call         : Rose.Command_Line.Launch.Launch_Call;
   Input_Client : aliased Rose.Interfaces.Stream_Reader.Client
     .Stream_Reader_Client;
   Input        : Rose.Core.Tally_Streams.Input.Cursor
     (Input_Client'Access,
      Rose.Core.Tally_Streams.Input.Default_Capacity);
   Output       : Rose.Interfaces.Stream_Writer.Client.Stream_Writer_Client;
begin
   begin
      Rose.Command_Line.Launch.Declare_Cap (Call, "Input", 0);
      Rose.Command_Line.Launch.Declare_Cap (Call, "Output", 1);
      Rose.Command_Line.Launch.Receive (Call);
      Rose.Interfaces.Stream_Reader.Client.Open_Cap_Set
        (Input_Client,
         Rose.Command_Line.Launch.Cap_Argument (Call, 0));
      Rose.Interfaces.Stream_Writer.Client.Open_Cap_Set
        (Output,
         Rose.Command_Line.Launch.Cap_Argument (Call, 1));
      Input.Start;
      Rose.Command_Line.Launch.Set_Command_Line ("Rose.Core.Tally");
      Rose.Core.Tally (Input => Input, Output => Output);
      Rose.Command_Line.Launch.Complete (Call);
   exception
      when Rose.Interfaces.Objects.Interrupted =>
         Rose.Command_Line.Launch.Fail (Call, "interrupted");
   end;
end Rose.Core.Tally_Main;
