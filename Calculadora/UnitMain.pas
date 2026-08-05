unit UnitMain;
{
  ====================================================================
   Calculadora Retro-Moderna
   Visual: Cinza Windows 2000 + toque moderno
   Botões: gradiente + borda 3D animada (raise/depress + hover)
   Display: LCD verde estilo calculadora científica dos anos 2000
   Teclado: completo (0-9, operadores, Enter, Esc, Backspace)
  ====================================================================
}
interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Classes,
  Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.StdCtrls, Vcl.ExtCtrls,
  System.Math;

{ ── Paleta de cores (formato Delphi: $00BB_GG_RR) ─────────────── }
const
  { Fundo geral – cinza Windows 2000 }
  COR_CINZA        = TColor($00C8C8C8);
  { Faixa de acento no topo do frame }
  COR_ACENTO       = TColor($00686050);
  { Display LCD }
  COR_LCD_BG       = TColor($00D8DCC8);  { fundo creme claro     }
  COR_LCD_TEXTO    = TColor($00101010);  { texto preto principal }
  COR_LCD_DIM      = TColor($00505050);  { texto cinza (expressão) }
  COR_LCD_MARCA    = TColor($00909888);  { texto cinza suave (brand) }
  { Bordas dos botões – efeito 3D }
  COR_BT_HI        = $00F6F6F6;  { brilho (topo-esq) }
  COR_BT_MHI       = $00E0E0E0;  { brilho interno }
  COR_BT_SH        = $00787878;  { sombra interna }
  COR_BT_DK        = $00404040;  { sombra (baixo-dir) }
  { Gradientes dos botões }
  COR_NUM_C1       = TColor($00EBEBEB);  { numérico – topo claro }
  COR_NUM_C2       = TColor($00BEBEBE);  { numérico – base escuro }
  COR_FN_C1        = TColor($00DCDCDC);  { função – topo }
  COR_FN_C2        = TColor($00B0B0B0);  { função – base }
  COR_OP_C1        = TColor($00DEDAD2);  { operador – topo (crema) }
  COR_OP_C2        = TColor($00A8A49C);  { operador – base }
  COR_EQ_C1        = TColor($00B8C0C8);  { igual – topo (aço azulado) }
  COR_EQ_C2        = TColor($006070A0);  { igual – base (azul steel) }

{ Tag de estilo para os botões }
type
  TEstiloBotao = (ebNum, ebFn, ebOp, ebIgual);

  { ================================================================
     TBotaoRetro – botão customizado com:
       • Gradiente vertical no corpo
       • Borda 3D raised/depressed
       • Efeito hover (acende o topo)
       • Cantos arredondados via SetWindowRgn
    ================================================================ }
  TBotaoRetro = class(TCustomControl)
  private
    FEstilo     : TEstiloBotao;
    FPressionado: Boolean;
    FHover      : Boolean;
    procedure CMMouseEnter(var Msg: TMessage); message CM_MOUSEENTER;
    procedure CMMouseLeave(var Msg: TMessage); message CM_MOUSELEAVE;
    procedure DesenharGradiente(const R: TRect; C1, C2: TColor);
    procedure DesenharBorda3D  (const R: TRect; Pressed: Boolean);
  protected
    procedure Paint; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState;
                        X, Y: Integer); override;
    procedure MouseUp  (Button: TMouseButton; Shift: TShiftState;
                        X, Y: Integer); override;
    procedure CreateWnd; override;
  public
    { Construtor estático de conveniência }
    constructor Criar(AOwner: TWinControl;
      const ACaption: string;
      ALeft, ATop, AWidth, AHeight: Integer;
      AEstilo: TEstiloBotao;
      AOnClick: TNotifyEvent); reintroduce;
    property Caption;
    property OnClick;
  end;

  { ================================================================
     TFormCalculadora – formulário principal
    ================================================================ }
  TFormCalculadora = class(TForm)
    procedure FormCreate   (Sender: TObject);
    procedure FormKeyPress (Sender: TObject; var Key: Char);
    procedure FormKeyDown  (Sender: TObject; var Key: Word; Shift: TShiftState);
  private
    pnlFrame    : TPanel;
    pnlLCD      : TPanel;
    lblExpressao: TLabel;
    lblDisplay  : TLabel;

    FDisplay   : string;
    FOperando  : Double;
    FOperacao  : string;
    FNovoNum   : Boolean;
    FResultado : Boolean;

    procedure CriarLayout;
    procedure AddBotao(const Cap: string; Col, Row: Integer; Est: TEstiloBotao);

    procedure BtnClick(Sender: TObject);

    procedure FazNumero  (const N: string);
    procedure FazOperacao(const Op: string);
    procedure FazIgual;
    procedure FazLimpar;
    procedure FazDecimal;
    procedure FazSinal;
    procedure FazPorcento;
    procedure FazBackspace;

    procedure Atualizar;
    function  FmtNum  (V: Double): string;
    function  ParseNum(const S: string): Double;
    function  Calcular(A, B: Double; const Op: string): Double;
  end;

var
  FormCalculadora: TFormCalculadora;

implementation

{$R *.dfm}

{ ══════════════════════════════════════════════════════════════════
   TBotaoRetro – implementação
  ══════════════════════════════════════════════════════════════════ }

constructor TBotaoRetro.Criar(AOwner: TWinControl;
  const ACaption: string;
  ALeft, ATop, AWidth, AHeight: Integer;
  AEstilo: TEstiloBotao;
  AOnClick: TNotifyEvent);
begin
  inherited Create(AOwner);
  Parent        := AOwner;
  Caption       := ACaption;
  Left          := ALeft;
  Top           := ATop;
  Width         := AWidth;
  Height        := AHeight;
  FEstilo       := AEstilo;
  Cursor        := crHandPoint;
  OnClick       := AOnClick;
  DoubleBuffered := True;

  Font.Name  := 'Segoe UI';
  Font.Style := [fsBold];

  case AEstilo of
    ebNum  : begin Font.Size := 16; Font.Color := TColor($00202020); end;
    ebFn   : begin Font.Size := 14; Font.Color := TColor($00282828); end;
    ebOp   : begin Font.Size := 17; Font.Color := TColor($00181810); end;
    ebIgual: begin Font.Size := 17; Font.Color := clWhite;           end;
  end;
end;

{ Cantos arredondados via região de janela (raio 8 px) }
procedure TBotaoRetro.CreateWnd;
var
  Rgn: HRGN;
begin
  inherited;
  Rgn := CreateRoundRectRgn(0, 0, Width + 1, Height + 1, 10, 10);
  SetWindowRgn(Handle, Rgn, True);
end;

{ Gradiente vertical: de C1 (topo) a C2 (base) no rect R }
procedure TBotaoRetro.DesenharGradiente(const R: TRect; C1, C2: TColor);
var
  I, H      : Integer;
  R1,G1,B1  : Integer;
  R2,G2,B2  : Integer;
begin
  H := R.Bottom - R.Top;
  if H <= 0 then Exit;
  R1 := GetRValue(ColorToRGB(C1)); G1 := GetGValue(ColorToRGB(C1)); B1 := GetBValue(ColorToRGB(C1));
  R2 := GetRValue(ColorToRGB(C2)); G2 := GetGValue(ColorToRGB(C2)); B2 := GetBValue(ColorToRGB(C2));
  Canvas.Pen.Style := psSolid;
  for I := 0 to H - 1 do
  begin
    Canvas.Pen.Color := RGB(
      R1 + (R2 - R1) * I div H,
      G1 + (G2 - G1) * I div H,
      B1 + (B2 - B1) * I div H
    );
    Canvas.MoveTo(R.Left,  R.Top + I);
    Canvas.LineTo(R.Right, R.Top + I);
  end;
end;

{ Borda 3D: Pressed=True → afundado; False → elevado }
procedure TBotaoRetro.DesenharBorda3D(const R: TRect; Pressed: Boolean);
var
  Hi, MHi, Sh, Dk: TColor;
begin
  if Pressed then
  begin
    Hi  := TColor(COR_BT_DK);  MHi := TColor(COR_BT_SH);
    Sh  := TColor(COR_BT_MHI); Dk  := TColor(COR_BT_HI);
  end
  else
  begin
    Hi  := TColor(COR_BT_HI);  MHi := TColor(COR_BT_MHI);
    Sh  := TColor(COR_BT_SH);  Dk  := TColor(COR_BT_DK);
  end;

  Canvas.Pen.Style := psSolid;

  { Borda externa }
  Canvas.Pen.Color := Hi;
  Canvas.MoveTo(R.Left, R.Bottom - 1); Canvas.LineTo(R.Left, R.Top);
  Canvas.LineTo(R.Right - 1, R.Top);
  Canvas.Pen.Color := Dk;
  Canvas.MoveTo(R.Right - 1, R.Top); Canvas.LineTo(R.Right - 1, R.Bottom - 1);
  Canvas.LineTo(R.Left, R.Bottom - 1);

  { Borda interna }
  Canvas.Pen.Color := MHi;
  Canvas.MoveTo(R.Left + 1, R.Bottom - 2); Canvas.LineTo(R.Left + 1, R.Top + 1);
  Canvas.LineTo(R.Right - 2, R.Top + 1);
  Canvas.Pen.Color := Sh;
  Canvas.MoveTo(R.Right - 2, R.Top + 1); Canvas.LineTo(R.Right - 2, R.Bottom - 2);
  Canvas.LineTo(R.Left + 1, R.Bottom - 2);
end;

procedure TBotaoRetro.Paint;
var
  R, Inner : TRect;
  C1, C2   : TColor;
  Ofs      : Integer;
  TxtFlags : UINT;
begin
  R := ClientRect;

  { Seleciona cores do gradiente conforme o estilo }
  case FEstilo of
    ebNum  : begin C1 := COR_NUM_C1; C2 := COR_NUM_C2; end;
    ebFn   : begin C1 := COR_FN_C1;  C2 := COR_FN_C2;  end;
    ebOp   : begin C1 := COR_OP_C1;  C2 := COR_OP_C2;  end;
    ebIgual: begin C1 := COR_EQ_C1;  C2 := COR_EQ_C2;  end;
  else       begin C1 := COR_NUM_C1; C2 := COR_NUM_C2; end;
  end;

  { Hover: aclara ligeiramente o topo }
  if FHover and not FPressionado then
    C1 := TColor(Min($00FFFFFF, Integer(C1) + $00181818));

  { 1. Preenche área interior com gradiente }
  Inner := Rect(R.Left + 2, R.Top + 2, R.Right - 2, R.Bottom - 2);
  DesenharGradiente(Inner, C1, C2);

  { 2. Desenha borda 3D por cima }
  DesenharBorda3D(R, FPressionado);

  { 3. Texto centralizado (com 1 px de deslocamento ao pressionar) }
  Ofs      := Ord(FPressionado);
  Inner    := ClientRect;
  OffsetRect(Inner, Ofs, Ofs);
  Canvas.Brush.Style := bsClear;
  Canvas.Font.Assign(Font);
  TxtFlags := DT_CENTER or DT_VCENTER or DT_SINGLELINE;
  DrawText(Canvas.Handle, PChar(Caption), -1, Inner, TxtFlags);
end;

procedure TBotaoRetro.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited;
  if Button = mbLeft then begin FPressionado := True; Invalidate; end;
end;

procedure TBotaoRetro.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited;
  FPressionado := False;
  Invalidate;
end;

procedure TBotaoRetro.CMMouseEnter(var Msg: TMessage);
begin FHover := True;  Invalidate; end;

procedure TBotaoRetro.CMMouseLeave(var Msg: TMessage);
begin FHover := False; FPressionado := False; Invalidate; end;

{ ══════════════════════════════════════════════════════════════════
   TFormCalculadora – construção do layout
  ══════════════════════════════════════════════════════════════════ }

procedure TFormCalculadora.CriarLayout;
var
  pnlAccent  : TPanel;
  pnlSep     : TPanel;
  lblTitulo  : TLabel;
  lblModelo  : TLabel;
  lblMarca   : TLabel;
  lblModLcd  : TLabel;
begin
  Color          := COR_CINZA;
  DoubleBuffered := True;

  { ── Frame principal com borda elevada (visual Windows 2000) ── }
  pnlFrame := TPanel.Create(Self);
  pnlFrame.Parent     := Self;
  pnlFrame.Left       := 5;
  pnlFrame.Top        := 5;
  pnlFrame.Width      := 340;
  pnlFrame.Height     := 565;
  pnlFrame.BevelOuter := bvRaised;
  pnlFrame.BevelWidth := 2;
  pnlFrame.Color      := COR_CINZA;
  pnlFrame.Caption    := '';

  { ── Faixa de acento colorida no topo (toque moderno) ────────── }
  pnlAccent := TPanel.Create(Self);
  pnlAccent.Parent     := pnlFrame;
  pnlAccent.Left       := 0;
  pnlAccent.Top        := 0;
  pnlAccent.Width      := 340;
  pnlAccent.Height     := 6;
  pnlAccent.BevelOuter := bvNone;
  pnlAccent.Color      := COR_ACENTO;
  pnlAccent.Caption    := '';

  { ── Título do aplicativo ─────────────────────────────────────── }
  lblTitulo := TLabel.Create(Self);
  lblTitulo.Parent      := pnlFrame;
  lblTitulo.AutoSize    := False;
  lblTitulo.Left        := 10;
  lblTitulo.Top         := 10;
  lblTitulo.Width       := 200;
  lblTitulo.Height      := 20;
  lblTitulo.Caption     := '◆  CALCULADORA DIGITAL';
  lblTitulo.Font.Name   := 'Segoe UI';
  lblTitulo.Font.Size   := 8;
  lblTitulo.Font.Style  := [fsBold];
  lblTitulo.Font.Color  := TColor($00404040);
  lblTitulo.Transparent := True;

  { Número do modelo (lado direito do título) }
  lblModelo := TLabel.Create(Self);
  lblModelo.Parent      := pnlFrame;
  lblModelo.AutoSize    := False;
  lblModelo.Left        := 210;
  lblModelo.Top         := 10;
  lblModelo.Width       := 120;
  lblModelo.Height      := 20;
  lblModelo.Alignment   := taRightJustify;
  lblModelo.Caption     := 'MODEL: DX-2000';
  lblModelo.Font.Name   := 'Segoe UI';
  lblModelo.Font.Size   := 7;
  lblModelo.Font.Style  := [];
  lblModelo.Font.Color  := TColor($00606060);
  lblModelo.Transparent := True;

  { ── Display LCD ──────────────────────────────────────────────── }
  pnlLCD := TPanel.Create(Self);
  pnlLCD.Parent     := pnlFrame;
  pnlLCD.Left       := 8;
  pnlLCD.Top        := 34;
  pnlLCD.Width      := 324;
  pnlLCD.Height     := 122;
  pnlLCD.BevelOuter := bvLowered;
  pnlLCD.BevelWidth := 2;
  pnlLCD.Color      := COR_LCD_BG;
  pnlLCD.Caption    := '';

  { Marca no LCD (canto superior esquerdo) }
  lblMarca := TLabel.Create(Self);
  lblMarca.Parent      := pnlLCD;
  lblMarca.AutoSize    := False;
  lblMarca.Left        := 6;
  lblMarca.Top         := 5;
  lblMarca.Width       := 150;
  lblMarca.Height      := 16;
  lblMarca.Caption     := 'DIGIT  PRO';
  lblMarca.Font.Name   := 'Consolas';
  lblMarca.Font.Size   := 8;
  lblMarca.Font.Style  := [fsBold];
  lblMarca.Font.Color  := COR_LCD_MARCA;
  lblMarca.Transparent := True;

  { Modelo no LCD (canto superior direito) }
  lblModLcd := TLabel.Create(Self);
  lblModLcd.Parent      := pnlLCD;
  lblModLcd.AutoSize    := False;
  lblModLcd.Left        := 6;
  lblModLcd.Top         := 5;
  lblModLcd.Width       := 308;
  lblModLcd.Height      := 16;
  lblModLcd.Alignment   := taRightJustify;
  lblModLcd.Caption     := 'DX-2000';
  lblModLcd.Font.Name   := 'Consolas';
  lblModLcd.Font.Size   := 8;
  lblModLcd.Font.Style  := [];
  lblModLcd.Font.Color  := COR_LCD_MARCA;
  lblModLcd.Transparent := True;

  { Linha fina separadora dentro do LCD }
  pnlSep := TPanel.Create(Self);
  pnlSep.Parent     := pnlLCD;
  pnlSep.Left       := 6;
  pnlSep.Top        := 24;
  pnlSep.Width      := 308;
  pnlSep.Height     := 1;
  pnlSep.BevelOuter := bvNone;
  pnlSep.Color      := COR_LCD_DIM;
  pnlSep.Caption    := '';

  { Linha de expressão (p.ex.: "125 + 38 =") }
  lblExpressao := TLabel.Create(Self);
  lblExpressao.Parent      := pnlLCD;
  lblExpressao.AutoSize    := False;
  lblExpressao.Left        := 6;
  lblExpressao.Top         := 28;
  lblExpressao.Width       := 308;
  lblExpressao.Height      := 20;
  lblExpressao.Alignment   := taRightJustify;
  lblExpressao.Caption     := '';
  lblExpressao.Font.Name   := 'Consolas';
  lblExpressao.Font.Size   := 11;
  lblExpressao.Font.Color  := COR_LCD_DIM;
  lblExpressao.Transparent := True;

  { Número principal – grande }
  lblDisplay := TLabel.Create(Self);
  lblDisplay.Parent      := pnlLCD;
  lblDisplay.AutoSize    := False;
  lblDisplay.Left        := 6;
  lblDisplay.Top         := 52;
  lblDisplay.Width       := 308;
  lblDisplay.Height      := 62;
  lblDisplay.Alignment   := taRightJustify;
  lblDisplay.Layout      := tlCenter;
  lblDisplay.Caption     := '0';
  lblDisplay.Font.Name   := 'Consolas';
  lblDisplay.Font.Size   := 34;
  lblDisplay.Font.Style  := [fsBold];
  lblDisplay.Font.Color  := COR_LCD_TEXTO;
  lblDisplay.Transparent := True;

  { ── Separador horizontal entre display e botões ─────────────── }
  pnlSep := TPanel.Create(Self);
  pnlSep.Parent     := pnlFrame;
  pnlSep.Left       := 8;
  pnlSep.Top        := 162;
  pnlSep.Width      := 324;
  pnlSep.Height     := 2;
  pnlSep.BevelOuter := bvLowered;
  pnlSep.Color      := COR_CINZA;
  pnlSep.Caption    := '';

  { ── Grade de botões ─────────────────────────────────────────── }
  {  Linha 0: C   ⌫   %   ÷  }
  AddBotao('C',  0, 0, ebFn);    AddBotao('⌫', 1, 0, ebFn);
  AddBotao('%',  2, 0, ebFn);    AddBotao('÷',  3, 0, ebOp);
  {  Linha 1: 7   8   9   ×  }
  AddBotao('7',  0, 1, ebNum);   AddBotao('8',  1, 1, ebNum);
  AddBotao('9',  2, 1, ebNum);   AddBotao('×',  3, 1, ebOp);
  {  Linha 2: 4   5   6   −  }
  AddBotao('4',  0, 2, ebNum);   AddBotao('5',  1, 2, ebNum);
  AddBotao('6',  2, 2, ebNum);   AddBotao('−',  3, 2, ebOp);
  {  Linha 3: 1   2   3   +  }
  AddBotao('1',  0, 3, ebNum);   AddBotao('2',  1, 3, ebNum);
  AddBotao('3',  2, 3, ebNum);   AddBotao('+',  3, 3, ebOp);
  {  Linha 4: ±   0   ,   =  }
  AddBotao('±',  0, 4, ebFn);    AddBotao('0',  1, 4, ebNum);
  AddBotao(',',  2, 4, ebNum);   AddBotao('=',  3, 4, ebIgual);
end;

procedure TFormCalculadora.AddBotao(const Cap: string; Col, Row: Integer; Est: TEstiloBotao);
const
  ML  = 8;    { margem lateral (relativa ao pnlFrame) }
  MT  = 170;  { topo da 1ª linha de botões            }
  BW  = 74;   { largura do botão                      }
  BH  = 68;   { altura do botão                       }
  GAP = 8;    { espaçamento entre botões              }
var
  X, Y: Integer;
begin
  X := ML + Col * (BW + GAP);
  Y := MT + Row * (BH + GAP);
  TBotaoRetro.Criar(pnlFrame, Cap, X, Y, BW, BH, Est, BtnClick);
end;

{ ══════════════════════════════════════════════════════════════════
   TFormCalculadora – eventos
  ══════════════════════════════════════════════════════════════════ }

procedure TFormCalculadora.FormCreate(Sender: TObject);
begin
  CriarLayout;
  FDisplay   := '0';
  FOperacao  := '';
  FOperando  := 0;
  FNovoNum   := True;
  FResultado := False;
  Atualizar;
end;

procedure TFormCalculadora.BtnClick(Sender: TObject);
var
  Cap: string;
begin
  if not (Sender is TBotaoRetro) then Exit;
  Cap := TBotaoRetro(Sender).Caption;

  if (Length(Cap) = 1) and (Cap[1] >= '0') and (Cap[1] <= '9') then
    FazNumero(Cap)
  else if Cap = ','  then FazDecimal
  else if Cap = 'C'  then FazLimpar
  else if Cap = '⌫'  then FazBackspace
  else if Cap = '±'  then FazSinal
  else if Cap = '%'  then FazPorcento
  else if Cap = '='  then FazIgual
  else                    FazOperacao(Cap);
end;

{ Suporte a teclado }
procedure TFormCalculadora.FormKeyPress(Sender: TObject; var Key: Char);
begin
  case Key of
    '0'..'9' : FazNumero(Key);
    '+':       FazOperacao('+');
    '-':       FazOperacao('−');
    '*':       FazOperacao('×');
    '/':       FazOperacao('÷');
    ',', '.':  FazDecimal;
    '=', #13:  FazIgual;
    #27:       FazLimpar;
    '%':       FazPorcento;
  end;
  Key := #0;
end;

procedure TFormCalculadora.FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if Key = VK_BACK then begin FazBackspace; Key := 0; end;
end;

{ ══════════════════════════════════════════════════════════════════
   Lógica da calculadora
  ══════════════════════════════════════════════════════════════════ }

function TFormCalculadora.ParseNum(const S: string): Double;
var
  Tmp: string;
begin
  Tmp    := StringReplace(S, ',', FormatSettings.DecimalSeparator, [rfReplaceAll]);
  Result := StrToFloatDef(Tmp, 0);
end;

function TFormCalculadora.FmtNum(V: Double): string;
begin
  if IsNan(V) or IsInfinite(V) then begin Result := 'Erro'; Exit; end;
  if (Frac(V) = 0) and (Abs(V) < 1E15) then
    Result := FormatFloat('0', V)
  else
  begin
    Result := FormatFloat('0.##########', V);
    Result := StringReplace(Result, FormatSettings.DecimalSeparator, ',', [rfReplaceAll]);
  end;
end;

function TFormCalculadora.Calcular(A, B: Double; const Op: string): Double;
begin
  if      Op = '+' then Result := A + B
  else if Op = '−' then Result := A - B
  else if Op = '×' then Result := A * B
  else if Op = '÷' then
    if B = 0 then Result := Infinity
    else          Result := A / B
  else             Result := B;
end;

{ Atualiza o display e ajusta o tamanho da fonte conforme o comprimento }
procedure TFormCalculadora.Atualizar;
begin
  lblDisplay.Caption := FDisplay;
  if      Length(FDisplay) > 13 then lblDisplay.Font.Size := 20
  else if Length(FDisplay) > 10 then lblDisplay.Font.Size := 26
  else if Length(FDisplay) > 7  then lblDisplay.Font.Size := 30
  else                               lblDisplay.Font.Size := 34;
end;

procedure TFormCalculadora.FazNumero(const N: string);
begin
  if FDisplay = 'Erro' then FazLimpar;
  if FNovoNum or FResultado then
  begin
    FDisplay   := N;
    FNovoNum   := False;
    FResultado := False;
  end
  else
  begin
    if FDisplay = '0' then FDisplay := N
    else if Length(FDisplay) < 15 then FDisplay := FDisplay + N;
  end;
  Atualizar;
end;

procedure TFormCalculadora.FazDecimal;
begin
  if FDisplay = 'Erro' then FazLimpar;
  if FNovoNum or FResultado then
  begin
    FDisplay   := '0,';
    FNovoNum   := False;
    FResultado := False;
  end
  else if Pos(',', FDisplay) = 0 then
    FDisplay := FDisplay + ',';
  Atualizar;
end;

procedure TFormCalculadora.FazOperacao(const Op: string);
var
  ValAtual: Double;
begin
  if FDisplay = 'Erro' then Exit;
  ValAtual := ParseNum(FDisplay);

  if (FOperacao <> '') and (not FNovoNum) then
  begin
    FOperando := Calcular(FOperando, ValAtual, FOperacao);
    if IsInfinite(FOperando) then
    begin
      FDisplay             := 'Erro';
      FOperacao            := '';
      FNovoNum             := True;
      FResultado           := True;
      lblExpressao.Caption := 'Divisão por zero';
      Atualizar;
      Exit;
    end;
    FDisplay := FmtNum(FOperando);
  end
  else
    FOperando := ValAtual;

  FOperacao            := Op;
  FNovoNum             := True;
  FResultado           := False;
  lblExpressao.Caption := FmtNum(FOperando) + ' ' + Op;
  lblDisplay.Caption   := FDisplay;
end;

procedure TFormCalculadora.FazIgual;
var
  ValAtual, Res: Double;
begin
  if (FDisplay = 'Erro') or (FOperacao = '') then Exit;
  ValAtual := ParseNum(FDisplay);
  Res      := Calcular(FOperando, ValAtual, FOperacao);
  lblExpressao.Caption := FmtNum(FOperando) + ' ' + FOperacao +
                          ' ' + FmtNum(ValAtual) + ' =';
  if IsInfinite(Res) then
  begin
    FDisplay             := 'Erro';
    lblExpressao.Caption := 'Divisão por zero';
  end
  else
    FDisplay := FmtNum(Res);
  FOperando  := Res;
  FOperacao  := '';
  FNovoNum   := True;
  FResultado := True;
  Atualizar;
end;

procedure TFormCalculadora.FazLimpar;
begin
  FDisplay             := '0';
  FOperando            := 0;
  FOperacao            := '';
  FNovoNum             := True;
  FResultado           := False;
  lblExpressao.Caption := '';
  Atualizar;
end;

procedure TFormCalculadora.FazSinal;
var
  V: Double;
begin
  if (FDisplay = 'Erro') or (FDisplay = '0') then Exit;
  V        := ParseNum(FDisplay);
  V        := -V;
  FDisplay := FmtNum(V);
  FNovoNum := False;
  Atualizar;
end;

procedure TFormCalculadora.FazPorcento;
var
  V: Double;
begin
  if FDisplay = 'Erro' then Exit;
  V        := ParseNum(FDisplay);
  V        := V / 100;
  FDisplay := FmtNum(V);
  FNovoNum := False;
  Atualizar;
end;

procedure TFormCalculadora.FazBackspace;
begin
  if FNovoNum or FResultado then Exit;
  if FDisplay = 'Erro' then begin FazLimpar; Exit; end;
  if Length(FDisplay) <= 1 then
    FDisplay := '0'
  else
  begin
    Delete(FDisplay, Length(FDisplay), 1);
    if (FDisplay = '-') or (FDisplay = '') then FDisplay := '0';
  end;
  Atualizar;
end;

end.
