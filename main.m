clc
clear
close all

%% 需要仿真的编码

% 1.卷积码（软判决）
convSoft.name = '卷积码(171,133)软判决';
convSoft.encFunc = @(x) convenc(x, poly2trellis(7,[171 133]));
convSoft.decFunc = @(y) vitdec(y, poly2trellis(7,[171 133]), 42, 'trunc', 'unquant');
convSoft.rate = 1/2;          % 码率
convSoft.delay = 42;           % 译码延迟（卷积码取6*约束长度）
convSoft.decisionType = 'soft';
convSoft.blockK = 64;
convSoft.blockN = 128;


% 2.汉明码（硬判决分组码）
hamming.name = '汉明码(7,4)';
hamming.encFunc = @(x) encode(x,7,4,'hamming/binary');
hamming.decFunc = @(y) decode(y,7,4,'hamming/binary');
hamming.rate = 4/7;            % 码率
hamming.delay = 0;              % 分组码无延迟
hamming.decisionType = 'hard';
hamming.blockK = 4;             % 信息位长度（分组码必需）
hamming.blockN = 7;             % 码字长度（分组码必需）


% 3.(648,486)LDPC码
P = [16 17 22 24  9  3 14 -1  4  2  7 -1 26 -1  2 -1 21 -1  1  0 -1 -1 -1 -1
     25 12 12  3  3 26  6 21 -1 15 22 -1 15 -1  4 -1 -1 16 -1  0  0 -1 -1 -1
     25 18 26 16 22 23  9 -1  0 -1  4 -1  4 -1  8 23 11 -1 -1 -1  0  0 -1 -1
      9  7  0  1 17 -1 -1  7  3 -1  3 23 -1 16 -1 -1 21 -1  0 -1 -1  0  0 -1
     24  5 26  7  1 -1 -1 15 24 15 -1  8 -1 13 -1 13 -1 11 -1 -1 -1 -1  0  0
      2  2 19 14 24  1 15 19 -1 21 -1  2 -1 24 -1  3 -1  2  1 -1 -1 -1 -1  0
    ];
blockSize = 27;
pcmatrix = ldpcQuasiCyclicMatrix(blockSize,P);
cfgLDPCEnc = ldpcEncoderConfig(pcmatrix);
cfgLDPCDec = ldpcDecoderConfig(pcmatrix);
maxnumiter = 10;
ldpc.name = 'LDPC(648,486)';
ldpc.encFunc = @(x) ldpcEncode(x', cfgLDPCEnc);
ldpc.decFunc = @(y) ldpcDecode(y', cfgLDPCDec, maxnumiter);
ldpc.rate = 3/4;
ldpc.delay = 0;
ldpc.decisionType = 'soft';
ldpc.blockK = 486;
ldpc.blockN = 648;

encoders = [convSoft,hamming,ldpc]; 

%% 仿真主体

EbN0dB = 0:1:10;         % 仿真的 Eb/No 范围
maxNumErrs = 1e5;        % 每个信噪比下目标错误比特数 (用于提前停止)
maxNumBits = 1e6;        % 每个信噪比下最大仿真比特数
auto = 1;

BER_results = Channel_Coding_BER_Testbench(encoders, EbN0dB, maxNumErrs, maxNumBits);

BER_Plot(auto);



