with Rose.Capabilities;

package Rose.Core.Sort_Client is

   procedure Call
     (Endpoint   : Rose.Capabilities.Capability;
      Key        : String;
      Input      : Rose.Capabilities.Capability;
      Output     : Rose.Capabilities.Capability;
      Descending : Boolean := False);

end Rose.Core.Sort_Client;
