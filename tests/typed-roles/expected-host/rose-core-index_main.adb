with Rose.Command_Line.Host;
with Rose.Core.Index;
with Rose.Core.Index_Metadata;
with Rose.Core.Index_Streams;
with Rose.Host.Streams;

procedure Rose.Core.Index_Main is
   Call                   : Rose.Command_Line.Host.Launch_Call;
   Standard_Output_Client : aliased Rose.Host.Streams.Writer;
   Standard_Output        : Rose.Core.Index_Streams.Standard_Output.Writer
     (Standard_Output_Client'Access,
      Rose.Core.Index_Streams.Standard_Output.Default_Capacity);
begin
   Rose.Command_Line.Host.Receive (Call, Rose.Core.Index_Metadata.Text);
   Rose.Host.Streams.Open (Standard_Output_Client, "");
   Rose.Core.Index
     (Standard_Output => Standard_Output,
      Count => Rose.Command_Line.Host.Natural_Argument (Call, 0));
   Standard_Output.Flush;
   Rose.Command_Line.Host.Complete (Call);
exception
   when E : Rose.Command_Line.Command_Failed =>
      Rose.Command_Line.Host.Fail (Call, E);
   when Rose.Command_Line.Host.Stopped =>
      null;
end Rose.Core.Index_Main;
