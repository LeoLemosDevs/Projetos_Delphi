program Calculadora;

uses
  Vcl.Forms,
  UnitMain in 'UnitMain.pas' {FormCalculadora};

{$R *.res}

begin
  Application.Initialize;
  Application.MainFormOnTaskbar := True;
  Application.Title := 'Calculadora';
  Application.CreateForm(TFormCalculadora, FormCalculadora);
  Application.Run;
end.
