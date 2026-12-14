with Rose.Capabilities;
with Rose.Command_Line.Launch;
with Rose.Core.Copy;
with Rose.Core.Copy_Metadata;
with Rose.Interfaces.File.Client;
with Rose.Interfaces.Journal.Client;
with Rose.Interfaces.Objects;
with Rose.Interfaces.Stream_Writer.Client;
with Rose.Interfaces.Transactional.Client;
with Rose.Interfaces.Transactional_Writable_File.Client;
with Rose.Interfaces.Writable_Directory.Client;
with Rose.Interfaces.Writable_File.Client;
with Rose.System_Calls;
with Rose.Texts;
pragma Unreferenced (Rose.Core.Copy_Metadata);

procedure Rose.Core.Copy_Main is
   Call    : Rose.Command_Line.Launch.Launch_Call;
   Logging : Rose.Interfaces.Stream_Writer.Client.Stream_Writer_Client;
   Source  : Rose.Interfaces.File.Client.File_Client;
   Target  : Rose.Interfaces.Writable_File.Client.Writable_File_Client;
   Root    : Rose.Interfaces.Writable_Directory.Client
     .Writable_Directory_Client;
   Batch   : Rose.Interfaces.Transactional.Client.Transactional_Client;
   Draft   : Rose.Interfaces.Transactional_Writable_File.Client
     .Transactional_Writable_File_Client;
   Ledger  : Rose.Interfaces.Journal.Client.Journal_Client;
   Copied  : Rose.Capabilities.Capability;
   Count   : Natural;
   Report  : Rose.Command_Line.Text;
begin
   begin
      Rose.Command_Line.Launch.Declare_Cap (Call, "Standard_Error", 0);
      Rose.Command_Line.Launch.Declare_Cap (Call, "Logging", 1);
      Rose.Command_Line.Launch.Declare_Cap (Call, "Create_Endpoint", 2);
      Rose.Command_Line.Launch.Declare_Cap (Call, "Delete_Cap", 3);
      Rose.Command_Line.Launch.Declare_Cap (Call, "Source", 4, True);
      Rose.Command_Line.Launch.Declare_Cap (Call, "Target", 5, True);
      Rose.Command_Line.Launch.Declare_Cap (Call, "Root", 6, True);
      Rose.Command_Line.Launch.Declare_Cap (Call, "Batch", 7, True);
      Rose.Command_Line.Launch.Declare_Cap (Call, "Draft", 8, True);
      Rose.Command_Line.Launch.Declare_Cap (Call, "Ledger", 9, True);
      Rose.Command_Line.Launch.Declare_Boolean (Call, "Verbose", 0, False);
      Rose.Command_Line.Launch.Declare_String (Call, "Note", 1, "none");
      Rose.Command_Line.Launch.Receive (Call);
      Rose.Command_Line.Launch.Use_Role (Call, "Standard_Error", 0);
      Rose.Command_Line.Launch.Use_Role (Call, "Logging", 1);
      Rose.Interfaces.Stream_Writer.Client.Open
        (Logging,
         Rose.Command_Line.Launch.Cap_Argument (Call, 1));
      Rose.Command_Line.Launch.Use_Role (Call, "Create_Endpoint", 2);
      Rose.Command_Line.Launch.Use_Role (Call, "Delete_Cap", 3);
      Rose.Interfaces.File.Client.Open
        (Source,
         Rose.Command_Line.Launch.Cap_Argument (Call, 4));
      Rose.Interfaces.Writable_File.Client.Open
        (Target,
         Rose.Command_Line.Launch.Cap_Argument (Call, 5));
      Rose.Interfaces.Writable_Directory.Client.Open
        (Root,
         Rose.Command_Line.Launch.Cap_Argument (Call, 6));
      Rose.Interfaces.Transactional.Client.Open
        (Batch,
         Rose.Command_Line.Launch.Cap_Argument (Call, 7));
      Rose.Interfaces.Transactional_Writable_File.Client.Open
        (Draft,
         Rose.Command_Line.Launch.Cap_Argument (Call, 8));
      Rose.Interfaces.Journal.Client.Open
        (Ledger,
         Rose.Command_Line.Launch.Cap_Argument (Call, 9));
      Rose.System_Calls.Use_Capabilities
        (Create_Endpoint => Rose.Command_Line.Launch.Cap_Argument (Call, 2),
         Delete_Cap => Rose.Command_Line.Launch.Cap_Argument (Call, 3));
      Rose.Command_Line.Launch.Set_Command_Line ("Rose.Core.Copy");
      Rose.Core.Copy
        (Logging => Logging,
         Source => Source,
         Target => Target,
         Root => Root,
         Batch => Batch,
         Draft => Draft,
         Ledger => Ledger,
         Copied => Copied,
         Count => Count,
         Verbose => Rose.Command_Line.Launch.Boolean_Argument (Call, 0),
         Report => Report,
         Note => Rose.Command_Line.Launch.String_Argument (Call, 1));
      Rose.Command_Line.Launch.Cap_Result (Call, 0, Copied);
      Rose.Command_Line.Launch.Natural_Result (Call, 1, Count);
      Rose.Command_Line.Launch.String_Result
        (Call,
         1,
         Rose.Texts.To_String (Report));
      Rose.Command_Line.Launch.Complete (Call);
   exception
      when Rose.Interfaces.Objects.Interrupted =>
         Rose.Command_Line.Launch.Fail (Call, "interrupted");
   end;
end Rose.Core.Copy_Main;
