with Rose.Command_Line.Host;
with Rose.Core.Upper;
with Rose.Core.Upper_Metadata;
with Rose.Core.Upper_Streams;
with Rose.Host.Streams;

procedure Rose.Core.Upper_Main is
   Call                   : Rose.Command_Line.Host.Launch_Call;
   Standard_Input_Client  : aliased Rose.Host.Streams.Reader;
   Standard_Input         : Rose.Core.Upper_Streams.Standard_Input.Cursor
     (Standard_Input_Client'Access,
      Rose.Core.Upper_Streams.Standard_Input.Default_Capacity);
   Standard_Output_Client : aliased Rose.Host.Streams.Writer;
   Standard_Output        : Rose.Core.Upper_Streams.Standard_Output.Writer
     (Standard_Output_Client'Access,
      Rose.Core.Upper_Streams.Standard_Output.Default_Capacity);
begin
   Rose.Command_Line.Host.Receive (Call, Rose.Core.Upper_Metadata.Text);
   Rose.Host.Streams.Open (Standard_Input_Client, "");
   Rose.Host.Streams.Open (Standard_Output_Client, "");
   Standard_Input.Start;
   Rose.Core.Upper
     (Standard_Input => Standard_Input,
      Standard_Output => Standard_Output);
   Standard_Output.Flush;
   Rose.Command_Line.Host.Complete (Call);
exception
   when E : Rose.Command_Line.Command_Failed =>
      Rose.Command_Line.Host.Fail (Call, E);
   when Rose.Command_Line.Host.Stopped =>
      null;
end Rose.Core.Upper_Main;
