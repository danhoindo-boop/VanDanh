%% Run after build_M4_AVG.m, or from the same directory
clc;
here=fileparts(mfilename('fullpath'));
if isempty(here), here=pwd; end
if ~bdIsLoaded('M4_AVG_15kW')
    run(fullfile(here,'build_M4_AVG.m'));
end
model='M4_AVG_15kW';
set_param(model,'StopTime','5108');
result=sim(model,'ReturnWorkspaceOutputs','on');
getlog=@(name) result.get(name);
spd=getlog('m4_speed_rpm'); vdc=getlog('m4_Vdc');
te=getlog('m4_Te'); tl=getlog('m4_Tload'); p=getlog('m4_Pload');
figM4 = figure('Name','M4 Average 5108s','Color','w', ...
    'Visible','on','Position',[100 80 1100 850]);
tiledlayout(4,1);
nexttile; plot(spd.Time,spd.Data); ylabel('speed (rpm)'); grid on;
nexttile; plot(vdc.Time,vdc.Data); ylabel('DC bus (V)'); grid on;
nexttile; plot(te.Time,te.Data,tl.Time,tl.Data); ylabel('Torque (Nm)'); legend('Te','Tload'); grid on;
nexttile; stairs(p.Time,p.Data/1000); ylabel('Load (kW)'); xlabel('t (s)'); grid on;
% Use the explicit figure handle, not gcf (which can refer to another window).
pngPath = fullfile(here,'M4_AVG_results.png');
drawnow;
if ~isgraphics(figM4,'figure')
    error('The M4 results figure was closed before image export.');
end
try
    exportgraphics(figM4,pngPath,'Resolution',300);
catch exportME
    warning('exportgraphics failed (%s). Trying print -dpng.',exportME.message);
    try
        print(figM4,pngPath,'-dpng','-r300');
    catch printME
        warning('print failed (%s). Trying saveas.',printME.message);
        saveas(figM4,pngPath);
    end
end
fprintf('Saved figure: %s\n',pngPath);
% Observed simulation data, not predetermined predictions.
stages=[8 908 12; 908 2108 10; 2108 3908 7; 3908 4808 15; 4808 5108 10];
fid=fopen(fullfile(here,'M4_AVG_results.csv'),'w');
fprintf(fid,'stage,start_s,end_s,load_kW,mean_speed_rpm,mean_Vdc_V,mean_Te_Nm,mean_Tload_Nm\n');
for i=1:size(stages,1)
    a=stages(i,1); b=stages(i,2);
    idx1=spd.Time>=max(a,b-20) & spd.Time<=b;
    idx2=vdc.Time>=max(a,b-20) & vdc.Time<=b;
    idx3=te.Time>=max(a,b-20) & te.Time<=b;
    idx4=tl.Time>=max(a,b-20) & tl.Time<=b;
    fprintf(fid,'%d,%.0f,%.0f,%.0f,%.6f,%.6f,%.6f,%.6f\n',...
        i,a,b,stages(i,3),mean(spd.Data(idx1)),mean(vdc.Data(idx2)),...
        mean(te.Data(idx3)),mean(tl.Data(idx4)));
end
fclose(fid);
fprintf('MATLAB SIM COMPLETED: output PNG and CSV saved in %s\n',here);
