with Idle.Syntax;

package Idle.Targets.Kernel is

   procedure List_Views (Item : Idle.Syntax.Interface_Declaration);
   --  Write each view that Item declares to standard output, one to a
   --  line, for Rose's views.txt (idle#142; see Records.View_Lines).

   procedure Generate
     (Item             : Idle.Syntax.Interface_Declaration;
      Output_Directory : String;
      Target           : Idle.Targets.Target := Kernel_Target;
      Command_Clients  : Boolean := False);
   --  Write the units for Item, for Target, to Output_Directory. For a
   --  command or an IDL package, see Idle.Targets.Kernel.Commands; a role
   --  has none. If Command_Clients is True, a command has only its client
   --  written (idle#103), for a program that launches it; Target must be
   --  the user target. For an interface, they are the packages that implement
   --  it:
   --
   --    Rose.Interfaces.<Name>         the endpoint ids of the interface
   --                                   and of each of its subprograms
   --    Rose.Interfaces.<Name>.Client  calls through the interface
   --    Rose.Interfaces.<Name>.Server  handles calls through it
   --
   --  The packages use the encoding of the original IDL compiler (see
   --  Idle.Targets.Kernel.Types), and interoperate with code it generated
   --  and with the kernel. Not yet supported: results that are storage
   --  arrays, and more than one string or array in a subprogram. These,
   --  and unknown types, are reported as errors through Idle.Diagnostics,
   --  and nothing is written.
   --
   --  For the user target, the packages have the same names and the same
   --  encoding, from the same code, but:
   --
   --    Rose.Interfaces.<Name>  also declares <Name>_Object, a limited
   --                            interface with an abstract primitive for
   --                            each subprogram it declares, and
   --                            <Name>_Cap, which gives an object's cap
   --                            for the interface; its parents are those
   --                            of its IDL parents
   --    ...Client               <Name>_Client implements <Name>_Object,
   --                            and gets its caps on its first call; a
   --                            call that fails raises
   --                            Rose.Interfaces.Objects.Invocation_Error,
   --                            or Interrupted if an Interrupt cancelled
   --                            or refused it
   --    ...Server               <Name>_Interface, an interface for an
   --                            object that the program serves; Attach,
   --                            Publish and Interface_Cap; and Cap_Of,
   --                            for a served object's cap functions
   --
   --  An interface argument is an in out object of the interface, and an
   --  interface result is one too, built in place as a client. An out
   --  interface is a client that the subprogram opens. A string result is
   --  a String, and an out or in out string a Rose.Texts.Text. The
   --  interface package names other interfaces through limited with
   --  clauses.
   --
   --  An interface that is a Resource (Rose ADR 0010), because it, or an
   --  ancestor, is the interface Resource, has clients whose Close calls
   --  Release first. On the kernel target, the server's Release handler
   --  then removes the object's instance caps. On the user target, the
   --  server rescinds the object's caps and frees its slot, which Attach
   --  can then use again; without the rescind cap, it retires the slot.
   --  An interface that declares a Release of its own, without being a
   --  Resource, gets a warning.
   --
   --  The user target's units for a command are those of the kernel
   --  target, but that the command takes each interface argument, and
   --  each role member that is an interface, as an in out object of the
   --  interface, and an out or in out string as a Rose.Command_Line.Text.
   --
   --  The host target (idle#133) writes an interface's package as the
   --  user target does, and no client or server. Its units for a command
   --  are those of the user target, but for the main and the client: see
   --  Idle.Targets.Kernel.Commands.

end Idle.Targets.Kernel;
