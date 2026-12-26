with Rose.Interfaces.File.Client;
with Rose.Interfaces.Writable_Directory.Client;

procedure Rose.Core.Touch
  (Name      : String;
   Directory :
     Rose.Interfaces.Writable_Directory.Client.Writable_Directory_Client;
   Template  : Rose.Interfaces.File.Client.File_Client);
