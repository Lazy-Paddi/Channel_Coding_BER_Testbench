function BER_Plot(auto)
% 绘制BER曲线

    folder = './Simulation_Results';   % 目标文件夹
    if ~exist(folder, 'dir')
        error('文件夹不存在: %s', folder);
    end
    
    filename = [];
    if auto
        % 自动模式：获取文件夹下所有文件（排除子目录）
        files = dir(folder);
        files = files(~[files.isdir]);   % 仅保留文件
        
        % 只保留 .mat 文件（不区分大小写）
        isMatFile = endsWith(lower({files.name}), '.mat');
        files = files(isMatFile);
        
        if isempty(files)
            error('文件夹 ''%s'' 下没有 .mat 文件', folder);
        end
        
        % 按修改日期降序排序，取第一个（最新）
        [~, idx] = sort([files.datenum], 'descend');
        latestFile = files(idx(1));
        filename = latestFile.name;
        filepath = fullfile(folder, filename);
        
        fprintf('自动打开最新的 .mat 文件: %s\n', latestFile.name);
        load(filepath);
    
    else
        % 手动模式：弹出 GUI 选择文件
        [filename, pathname] = uigetfile('*.*', '选择要打开的文件', folder);
    
        if isequal(filename, 0)
            disp('未选择文件，操作已取消');
            return;
        end
    
        filepath = fullfile(pathname, filename);
        fprintf('手动选择文件: %s\n', filename);
        load(filepath);
    end
    
    numSchemes = length(encoders);
    markers = {'o', '+', '*', '.', 'x', 's', 'd', '^', 'v', '>', '<', 'p', 'h', ...
               'pentagram', 'hexagram', 'square', 'circle', 'diamond', 'v', '^'};
    colors = winter(numSchemes);
    
    figure('Position', [20, 50, 1500, 1200]);
    semilogy(EbN0dB, qfunc(sqrt(2 * 10.^(EbN0dB/10))), 'k--', 'LineWidth', 2); % 未编码 BPSK 理论值
    hold on;
    legend_strs = [{'Uncoded BPSK (Theory)'}];
    for sIdx = 1:numSchemes
        semilogy(EbN0dB, BER_results(sIdx, :),'Color', colors(sIdx, :), 'Marker', markers{sIdx}, ...
            'LineStyle', '-', 'LineWidth', 1.5, 'MarkerSize', 8);
        hold on; grid on;
        legend_strs = [legend_strs {encoders(sIdx).name}];
    end
    xlabel('E_b/N_0 (dB)', 'FontSize', 12, 'FontWeight', 'bold');
    ylabel('Bit Error Rate (BER)', 'FontSize', 12, 'FontWeight', 'bold');
    legend(legend_strs, 'Location', 'northeast', 'FontSize', 11);
    title(sprintf('信道编码BER对比'), 'FontSize', 14);
    set(gca, 'YMinorGrid', 'on');
    
    
    
    %% 保存最终图表
%     filename_split = split(filename,".");
%     figName = fullfile(folder, ['Plot_',filename_split{1,1}, '.png']);
%     saveas(gcf, figName);
%     fprintf('仿真完成！数据与图表已存入 %s 文件夹。\n', folder);

end


