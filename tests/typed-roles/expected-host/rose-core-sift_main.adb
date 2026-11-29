with Rose.Command_Line.Host;
with Rose.Core.Sift;
with Rose.Core.Sift_Metadata;
with Rose.Core.Sift_Streams;
with Rose.Host.Streams;

procedure Rose.Core.Sift_Main is
   Call                   : Rose.Command_Line.Host.Launch_Call;
   Standard_Input_Client  : aliased Rose.Host.Streams.Reader;
   Standard_Input         : Rose.Core.Sift_Streams.Standard_Input.Cursor
     (Standard_Input_Client'Access,
      Rose.Core.Sift_Streams.Standard_Input.Default_Capacity);
   Standard_Output_Client : aliased Rose.Host.Streams.Writer;
   Standard_Output        : Rose.Core.Sift_Streams.Standard_Output.Writer
     (Standard_Output_Client'Access,
      Rose.Core.Sift_Streams.Standard_Output.Default_Capacity);
begin
   Rose.Command_Line.Host.Receive (Call, Rose.Core.Sift_Metadata.Text);
   Rose.Host.Streams.Open (Standard_Input_Client, "");
   Rose.Host.Streams.Open (Standard_Output_Client, "");
   Standard_Input.Start;
   Rose.Core.Sift
     (Standard_Input => Standard_Input,
      Standard_Output => Standard_Output,
      Least => Rose.Command_Line.Host.Natural_Argument (Call, 0));
   Standard_Output.Flush;
   Rose.Command_Line.Host.Complete (Call);
exception
   when E : Rose.Command_Line.Command_Failed =>
      Rose.Command_Line.Host.Fail (Call, E);
   when Rose.Command_Line.Host.Stopped =>
      null;
end Rose.Core.Sift_Main;
