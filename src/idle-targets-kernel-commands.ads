with Idle.Syntax;

private package Idle.Targets.Kernel.Commands is

   procedure Generate_Command
     (Item             : Idle.Syntax.Interface_Declaration;
      Output_Directory : String;
      Target           : Idle.Targets.Target);
   --  Write the units for the command Item, Pkg.Name, to Output_Directory:
   --
   --    Pkg.Name           the procedure spec the author implements
   --    Pkg.Name_Main      the main, which receives the shell's launch
   --                       invocation, gives the standard streams to the
   --                       run-time system, decodes the arguments, calls
   --                       Pkg.Name, and completes the invocation, or,
   --                       for the user target, fails it with
   --                       "interrupted" if Pkg.Name raises
   --                       Rose.Interfaces.Objects.Interrupted
   --    Pkg.Name_Metadata  the command's metadata, in the .rose_command
   --                       section of the executable
   --
   --  For the user target, the command takes each interface argument,
   --  and each role member that is not a standard stream or system cap,
   --  as an in out object of the interface; the main passes it a client.
   --  The user target also writes Pkg.Name_Client (Generate_Client).
   --
   --  For the host target (idle#133), the spec is the user target's,
   --  the metadata has no linker section, and the main is built on
   --  Rose.Command_Line.Host: Receive binds the process's command line
   --  to the arguments by the metadata, each interface argument and role
   --  member is an object of its interface's host backing
   --  (Idle.Host_Backings), opened with the text the user gave for it,
   --  and Fail reports Rose.Command_Line.Command_Failed. Receive raises
   --  Rose.Command_Line.Host.Stopped when the command shouldn't run, once
   --  it has said why, and the main ends quietly. A server, a replaceable
   --  command, a system cap, an out or in out argument, a list of
   --  interfaces, and an interface with no backing are reported as
   --  errors, and nothing is written.
   --
   --  Item must have been checked by Idle.Commands.Check.

   procedure Generate_Client
     (Item             : Idle.Syntax.Interface_Declaration;
      Output_Directory : String);
   --  Write Pkg.Name_Client, for the user target, to Output_Directory: the
   --  launch call of the command Item, as the program that launched it
   --  makes it (idle#103). Its procedure Call takes the command endpoint,
   --  which Launch.Launch_Command returned, then the command's role
   --  members and arguments, in the order of the main's signature, and,
   --  for a replaceable server, Previous and Saved, which default to the
   --  null cap. Role members and interface arguments are caps, and an out
   --  interface is an out cap. It is made of the calls of
   --  Rose.Command_Line.Launch_Client, and raises
   --  Rose.Interfaces.Objects.Invocation_Error, with the command's
   --  message, if the call or the command fails, or
   --  Rose.Interfaces.Objects.Interrupted if an Interrupt that the caller
   --  handles cancelled the call.
   --
   --  Item must have been checked by Idle.Commands.Check.

   procedure Generate_Package
     (Item             : Idle.Syntax.Interface_Declaration;
      Output_Directory : String);
   --  Write the Ada package for the package Item, which holds its
   --  details, inherited ones included, as constants.

end Idle.Targets.Kernel.Commands;
