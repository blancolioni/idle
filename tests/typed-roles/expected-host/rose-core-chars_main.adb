with Rose.Command_Line.Host;
with Rose.Core.Chars;
with Rose.Core.Chars_Metadata;
with Rose.Core.Chars_Streams;
with Rose.Host.Streams;

procedure Rose.Core.Chars_Main is
   Call          : Rose.Command_Line.Host.Launch_Call;
   Input_Client  : aliased Rose.Host.Streams.Reader;
   Input         : Rose.Core.Chars_Streams.Input.Cursor
     (Input_Client'Access,
      Rose.Core.Chars_Streams.Input.Default_Capacity);
   Output_Client : aliased Rose.Host.Streams.Writer;
   Output        : Rose.Core.Chars_Streams.Output.Writer
     (Output_Client'Access,
      Rose.Core.Chars_Streams.Output.Default_Capacity);
begin
   Rose.Command_Line.Host.Receive (Call, Rose.Core.Chars_Metadata.Text);
   Rose.Host.Streams.Open
     (Input_Client,
      Rose.Command_Line.Host.Interface_Argument (Call, 0));
   Rose.Host.Streams.Open
     (Output_Client,
      Rose.Command_Line.Host.Interface_Argument (Call, 1));
   Input.Start;
   Rose.Core.Chars (Input => Input, Output => Output);
   Output.Flush;
   Rose.Command_Line.Host.Complete (Call);
exception
   when E : Rose.Command_Line.Command_Failed =>
      Rose.Command_Line.Host.Fail (Call, E);
   when Rose.Command_Line.Host.Stopped =>
      null;
end Rose.Core.Chars_Main;
