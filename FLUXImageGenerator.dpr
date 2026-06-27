program FLUXImageGenerator;

uses
  Vcl.Forms,
  uPrincipal in 'uPrincipal.pas' {FPrincipal},
  uServerManager in 'uServerManager.pas';

{$R *.res}

begin
  Application.Initialize;
  Application.MainFormOnTaskbar := True;
  Application.Title := 'FLUX Image Generator';
  Application.CreateForm(TFPrincipal, FPrincipal);
  Application.Run;
end.
