with Rose.Command_Line.Host;
with Rose.Core.Sort;
with Rose.Core.Sort_Metadata;
with Rose.Core.Sort_Streams;
with Rose.Host.Streams;

procedure Rose.Core.Sort_Main is
   Call          : Rose.Command_Line.Host.Launch_Call;
   Key           : Rose.Core.Sort_Streams.T.Field;
   Input_Client  : aliased Rose.Host.Streams.Reader;
   Input         : Rose.Core.Sort_Streams.T.Cursor
     (Input_Client'Access,
      Rose.Core.Sort_Streams.T.Default_Capacity);
   Output_Client : aliased Rose.Host.Streams.Writer;
   Output        : Rose.Core.Sort_Streams.T.Writer
     (Output_Client'Access,
      Rose.Core.Sort_Streams.T.Default_Capacity);
begin
   Rose.Command_Line.Host.Receive (Call, Rose.Core.Sort_Metadata.Text);
   Rose.Host.Streams.Open
     (Input_Client,
      Rose.Command_Line.Host.Interface_Argument (Call, 0));
   Rose.Host.Streams.Open
     (Output_Client,
      Rose.Command_Line.Host.Interface_Argument (Call, 1));
   Input.Start;
   Key :=
     Rose.Core.Sort_Streams.T.Find
       (Input,
        Rose.Command_Line.Host.String_Argument (Call, 1));
   Output.Start (Like => Input);
   Rose.Core.Sort
     (Key => Key,
      Input => Input,
      Output => Output,
      Descending => Rose.Command_Line.Host.Boolean_Argument (Call, 0));
   Output.Flush;
   Rose.Command_Line.Host.Complete (Call);
exception
   when E : Rose.Command_Line.Command_Failed =>
      Rose.Command_Line.Host.Fail (Call, E);
   when Rose.Command_Line.Host.Stopped =>
      null;
end Rose.Core.Sort_Main;
