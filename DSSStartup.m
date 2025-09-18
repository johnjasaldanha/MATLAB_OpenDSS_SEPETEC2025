function [ Start, Obj, Text ] = DSSStartup
%DSSStartup Função para inicializar o DSS.
% A função DSSStartUp do MATLAB inicia o OpenDSS e fornece um identificador para o DSS 
% por meio da variável Obj, que posteriormente é atribuída à variável DSSObj 
% quando a função retorna.

% Instancia o Objeto DSS.
Obj = actxserver('OpenDSSEngine.DSS');

% Inicia o DSS. Só precisa ser executada uma vez por sessão no MATLAB.
Start = Obj.Start(0);

% Define a iterface de texto: passa comandos de texto para o OpenDSS.
Text = Obj.Text;
end