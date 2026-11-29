with Rose.Capabilities;

package Rose.Core.Since_Client is

   procedure Call
     (Endpoint : Rose.Capabilities.Capability;
      Least    : Natural;
      Input    : Rose.Capabilities.Capability;
      Output   : Rose.Capabilities.Capability;
      T_View   : String);

end Rose.Core.Since_Client;
