close all; clear all; clc;

%% Comunicando e iniciando o OpenDSS
[DSSStartOK, DSSObj, DSSText] = DSSStartup;
if DSSStartOK
    disp('Inicializacao do OpenDSS bem-sucedida.')
else
    disp('DSS nao inicializou.');
    return
end

%% Dados para variação da potência ativa do BESS
limInf_P = 200; % Limite inferior da variação, em kW
limSup_P = 1500; % Limite superior da variação, em kW
passo_variacao_P = 10; % Passo da variação, em kW

% Vetor com todos as potências ativas do BESS a serem testadas
variacao_P_BESS = limInf_P:passo_variacao_P:limSup_P;

%% Dados para variação da capacidade do BESS
limInf_Cap = 2000; % Limite inferior da variação, em kWh
limSup_Cap = 15000; % Limite superior da variação, em kWh
passo_variacao_Cap = 100; % Passo da variação, em kWh

% Vetor com todos as capacidades do BESS a serem testadas
variacao_Cap_BESS = limInf_Cap:passo_variacao_Cap:limSup_Cap;

%% Processamento para testar as combinações entre P e Cap
[X_P_BESS,Y_Cap_BESS] = meshgrid(variacao_P_BESS,variacao_Cap_BESS);

X_P_BESS_new = reshape(X_P_BESS,[],1);
Y_Cap_BESS_new = reshape(Y_Cap_BESS,[],1);

% Atribuição de potência aparente para fins de simulação
S_equivalente = 1.20.*X_P_BESS_new;

% f_variar = zeros(length(X_P_BESS_new), 1);
numCasos = length(X_P_BESS_new);
perdas_totais = zeros(numCasos, 1);

%% Loop para variar o P_BESS e seu equivalente S_BESS
for i_variacao=1:1:numCasos
    %% Configurando a simulação diária com o arquivo do OpenDSS
    DSSCircuit = DSSObj.ActiveCircuit;
    DSSText.Command = 'Compile IEEE13Nodeckt.dss';

    DSSText.Command = 'Set mode = daily'; % Simulação diária
    DSSText.Command = 'Set stepsize = 1h'; % Passo de simulação
    numPassos = DSSCircuit.Solution.Number; % Número total de passos
    DSSText.Command = 'Set number = 1'; % Número de soluções por invocação do comando Solve

    %% Inserindo o BESS e alterando, ao mesmo tempo, Cap_BESS, P_BESS e S_BESS
    % Variáveis temporárias
    P_BESS = X_P_BESS_new(i_variacao);
    S_BESS = S_equivalente(i_variacao);
    Cap_BESS = Y_Cap_BESS_new(i_variacao);

    % Inserção do BESS com valores da iteração atual da varredura
    DSSText.Command = ['New Storage.BESS_no671 Phases=3 bus1=671.1.2.3 kV=4.16 conn=delta'...
        ' kWhrated=' num2str(Cap_BESS) ' kWrated=' num2str(P_BESS) ' kVA=' num2str(S_BESS)...
        ' %stored=50 %reserve=20 effcurve=Eff_BESS %idlingkW=0 %EffCharge=100 %EffDischarge=100'...
        ' model=1 state=idling dispmode=follow daily=BESS_curve_follow kvar=0'];

    % Vetor temporário para guardar perdas ativas por hora
    perdas_ativas = zeros(numPassos, 1);

    %% Loop de simulação baseada em tempo
    % Resolve o circuito para cada 1 hora
    for i_passo = 1:1:numPassos
        % Resolver o circuito. A cada nova execução, o OpenDSS automaticamente
        % passa para a próxima hora.
        DSSText.Command = 'Solve';
        perdas_ativas(i_passo) = DSSCircuit.Losses(1); % Perdas por hora para cada P_BESS
    end
    perdas_totais(i_variacao) = sum(perdas_ativas);
end

perdas_totais_new = reshape(perdas_totais./1e3,size(X_P_BESS));

%% Plots e resultados finais
figure()
surf(X_P_BESS,Y_Cap_BESS,perdas_totais_new)
colorbar
colormap jet;
shading interp;
xlabel('P_{BESS} (kW)')
ylabel('E_{BESS} (kWh)')
zlabel('Perdas ativas totais (kWh)')
hold on;
[min_val, idx] = min(perdas_totais_new(:));
[x_min, y_min] = ind2sub(size(perdas_totais_new), idx);
plot3(X_P_BESS(x_min, y_min), Y_Cap_BESS(x_min, y_min), min_val, 'ro', 'MarkerSize', 10, 'LineWidth', 2);
text(X_P_BESS(x_min, y_min), Y_Cap_BESS(x_min, y_min), min_val, 'Mínimo', 'VerticalAlignment', 'top', 'Color', 'red');
hold off;

figure()
surfc(X_P_BESS,Y_Cap_BESS,perdas_totais_new)
xlabel('P_{BESS} (kW)')
ylabel('E_{BESS} (kWh)')
zlabel('Perdas ativas totais (kWh)')
colorbar

fprintf('\n\nMenor(s) perda(s): \n');
[i,j]=find(perdas_totais_new==min(min(perdas_totais_new)));
for a=1:1:length(i)
    fprintf('Perdas: %f Wh, P_BESS: %f kW, E_BESS: %f kWh\n',perdas_totais_new(i(a),j(a)),X_P_BESS(i(a),j(a)),Y_Cap_BESS(i(a),j(a)));
end