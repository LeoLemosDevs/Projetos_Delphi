object FormCalculadora: TFormCalculadora
  Left = 0
  Top = 0
  BorderStyle = bsSingle
  Caption = 'Calculadora Digital'
  ClientHeight = 575
  ClientWidth = 350
  Color = $00C8C8C8
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -13
  Font.Name = 'Segoe UI'
  Font.Style = []
  KeyPreview = True
  Position = poScreenCenter
  OnCreate = FormCreate
  OnKeyDown = FormKeyDown
  OnKeyPress = FormKeyPress
  TextHeight = 16
end
