with Rose.Interfaces.Common.Named.Client;
with Rose.Interfaces.Files.Directory.Client;
with Rose.Interfaces.Measures.Counter.Client;

procedure Rose.Core.Tally
  (Counter_Service : Rose.Interfaces.Measures.Counter.Client.Counter_Client;
   Test_Library    : Rose.Interfaces.Files.Directory.Client.Directory_Client;
   Other_Library   : Rose.Interfaces.Files.Directory.Client.Directory_Client;
   Label           : Rose.Interfaces.Common.Named.Client.Named_Client;
   Source          : Rose.Interfaces.Common.Named.Client.Named_Client);
