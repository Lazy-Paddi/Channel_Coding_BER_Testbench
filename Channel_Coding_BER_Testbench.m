function [BER_results] = Channel_Coding_BER_Testbench(encoders, EbN0dB, maxNumErrs, maxNumBits)
% Channel_Coding_BER_Testbench  蒙特卡洛BER仿真主函数
% 输入参数：
%   encoders    结构体数组，每个元素须包含字段:
%               .name, .blockN, .blockK, .rate, .encFunc, .decFunc, .decisionType
%   EbN0dB      信噪比向量 (dB)
%   maxNumErrs  每个信噪比下目标错误比特数 (默认 1e4)
%   maxNumBits  每个信噪比下最大仿真比特数 (默认 1e6)

    % --- 参数检查 ---
    if nargin < 2
        error('至少需要 encoders 和 EbN0dB 两个输入参数。');
    end
    if nargin == 2
        maxNumErrs = 1e4;
        maxNumBits = 1e6;
    end

    % --- encoders 结构体字段校验 ---
    requiredFields = {'name', 'blockN', 'blockK', 'rate', 'encFunc', 'decFunc', 'decisionType'};
    for i = 1:length(encoders)
        missing = requiredFields(~isfield(encoders(i), requiredFields));
        if ~isempty(missing)
            error('encoders(%d) 缺少字段: %s', i, strjoin(missing, ', '));
        end
        if ~isa(encoders(i).encFunc, 'function_handle') || ~isa(encoders(i).decFunc, 'function_handle')
            error('encoders(%d).encFunc 和 .decFunc 必须是函数句柄。', i);
        end
        validTypes = {'soft', 'hard'};
        if ~any(strcmpi(encoders(i).decisionType, validTypes))
            error('encoders(%d).decisionType 必须是 ''soft'' 或 ''hard''。', i);
        end
    end

    batchSize = 200;         % parfor 批处理大小 (增加可提高CPU利用率)
    
    %% --- 自动保存设置 ---
    resDir = 'Simulation_Results';
    if ~exist(resDir, 'dir')
        mkdir(resDir);
    end
    timestamp = char(datetime('now', 'Format', 'yyyyMMdd_HHmm'));
    saveFileName = fullfile(resDir, ['BER_Sim_', timestamp, '.mat']);

    % 启动并行池 (自动检测CPU核心数)
    poolobj = gcp('nocreate');
    if isempty(poolobj)
        nCores = feature('numCores');
        parpool(min(nCores, 16));
    end
    
    %% 并行 Monte Carlo 仿真核心循环
    numSchemes = length(encoders);
    BER_results = zeros(numSchemes, length(EbN0dB));
    
    fprintf('开始信道编码仿真...\n');
    
    for sIdx = 1:numSchemes
        enc = encoders(sIdx);
        fprintf('\n--- 正在仿真: %s ---\n', enc.name);
        current_N = enc.blockN;
        current_K = enc.blockK;
        current_R = enc.rate;
        
        for snrIdx = 1:length(EbN0dB)
            
            snr = EbN0dB(snrIdx);
            snr_linear = 10^(snr / 10);
            sigma = sqrt(1 / (2 * current_R * snr_linear));
            
            totalErrs = 0;
            totalBits = 0;
            
            % 本地化函数句柄和决策类型（减少parfor中的广播开销）
            encFunc = enc.encFunc;
            decFunc = enc.decFunc;
            isSoft = strcmpi(enc.decisionType, 'soft');

            while (totalErrs < maxNumErrs) && (totalBits < maxNumBits)
                batchErrs = zeros(1, batchSize);

                parfor b = 1:batchSize
                    % 1. 生成随机信息比特
                    msg = randi([0 1], 1, current_K);

                    % 2. 编码
                    codeword = encFunc(msg);

                    % 3. BPSK 调制 (0 -> +1, 1 -> -1)
                    tx_signal = 1 - 2 * codeword;
                    tx_signal = tx_signal(:)';% 确保行向量

                    % 4. AWGN 信道
                    rx_signal = tx_signal + sigma * randn(1, current_N);

                    % 5. 解调（根据编码器指定的判决类型）
                    if isSoft
                        % 软判决：计算LLR
                        LLR = 2 * rx_signal / (sigma^2);
                        rxData = LLR;
                    else
                        % 硬判决（转为double避免类型不匹配）
                        rxData = double(rx_signal < 0);
                    end

                    % 6. 译码
                    msg_hat = decFunc(rxData);
                    msg_hat = msg_hat(:)';% 确保行向量

                    % 7. 统计错误
                    batchErrs(b) = sum(msg ~= msg_hat);
                end

                totalErrs = totalErrs + sum(batchErrs);
                totalBits = totalBits + batchSize * current_K;
            end
            
            BER_results(sIdx, snrIdx) = totalErrs / totalBits;
            fprintf('Eb/No = %.1f dB | BER = %.4e | Errs = %d/%d\n', ...
                    snr, BER_results(sIdx, snrIdx), totalErrs, totalBits);

            % ==========================================
            % 信噪比遍历早停机制
            % 跑满 maxNumBits 后 BER=0 则可安全跳过后续高 SNR
            % ==========================================
            if totalErrs == 0
                fprintf('  -> 触发早停：当前信噪比下BER=0，停止仿真该方案的更高信噪比。\n');
                break;
            end
        end
        % --- 在每个方案仿真结束后立即保存当前所有结果 ---
        fprintf('正在保存进度至: %s...\n', saveFileName);
        save(saveFileName, 'BER_results', 'EbN0dB', 'encoders');
    end

end