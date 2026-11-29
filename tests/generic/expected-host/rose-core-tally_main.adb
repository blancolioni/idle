with Rose.Command_Line.Host;
with Rose.Core.Tally;
with Rose.Core.Tally_Metadata;
with Rose.Core.Tally_Streams;
with Rose.Host.Streams;

procedure Rose.Core.Tally_Main is
   Call         : Rose.Command_Line.Host.Launch_Call;
   Input_Client : aliased Rose.Host.Streams.Reader;
   Input        : Rose.Core.Tally_Streams.Input.Cursor
     (Input_Client'Access,
      Rose.Core.Tally_Streams.Input.Default_Capacity);
   Output       : Rose.Host.Streams.Writer;
begin
   Rose.Command_Line.Host.Receive (Call, Rose.Core.Tally_Metadata.Text);
   Rose.Host.Streams.Open
     (Input_Client,
      Rose.Command_Line.Host.Interface_Argument (Call, 0));
   Rose.Host.Streams.Open
     (Output,
      Rose.Command_Line.Host.Interface_Argument (Call, 1));
   Input.Start;
   Rose.Core.Tally (Input => Input, Output => Output);
   Rose.Command_Line.Host.Complete (Call);
exception
   when E : Rose.Command_Line.Command_Failed =>
      Rose.Command_Line.Host.Fail (Call, E);
   when Rose.Command_Line.Host.Stopped =>
      null;
end Rose.Core.Tally_Main;
