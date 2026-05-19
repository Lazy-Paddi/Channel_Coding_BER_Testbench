clc
clear
close all

%% 需要仿真的编码

% 汉明码（硬判决分组码）
hamming.name = '汉明码(7,4)';
hamming.encFunc = @(x) encode(x,7,4,'hamming/binary');
hamming.decFunc = @(y) decode(y,7,4,'hamming/binary');
hamming.rate = 4/7;            % 码率
hamming.delay = 0;              % 分组码无延迟
hamming.decisionType = 'hard';
hamming.blockK = 4;             % 信息位长度（分组码必需）
hamming.blockN = 7;             % 码字长度（分组码必需）

% (64,57)TPC码（硬判决分组码）
TPC_64_57.name = 'TPC码(64,57)';
TPC_64_57.encFunc = @(x) tpcenc(x',[64;64],[57;57]);
TPC_64_57.decFunc = @(y) tpcdec(-y',[64;64],[57;57],[],4); % 迭代轮数4
TPC_64_57.rate = (57*57)/(64*64);            % 码率
TPC_64_57.delay = 0;              % 分组码无延迟
TPC_64_57.decisionType = 'soft';
TPC_64_57.blockK = 57*57;             % 信息位长度（分组码必需）
TPC_64_57.blockN = 64*64;             % 码字长度（分组码必需）

% (255,239)RS码（硬判决分组码） 需要先变成0-255的值
RS_255_239.name = 'RS码(255,239)';
RS_255_239.encFunc = @(x) func_CCSDS_RS_encoder(x,8,239);
RS_255_239.decFunc = @(y) func_CCSDS_RS_decoder(y,8,239);
RS_255_239.rate = 239/255;            % 码率
RS_255_239.delay = 0;              % 分组码无延迟
RS_255_239.decisionType = 'hard';
RS_255_239.blockK = 239*8;             % 信息位长度（分组码必需）
RS_255_239.blockN = 255*8;             % 码字长度（分组码必需）

% (63,39)BCH码（硬判决分组码） 需要输入GF域上的值！！！！！
BCH_63_39.name = 'BCH码(63,39)';
BCH_63_39.encFunc = @(x) func_BCH_encoder(x,63,39);
BCH_63_39.decFunc = @(y) func_BCH_decoder(y,63,39);
BCH_63_39.rate = 39/63;            % 码率
BCH_63_39.delay = 0;              % 分组码无延迟
BCH_63_39.decisionType = 'hard';
BCH_63_39.blockK = 39;             % 信息位长度（分组码必需）
BCH_63_39.blockN = 63;             % 码字长度（分组码必需）


% 卷积码（软判决）
convSoft.name = '卷积码(171,133)软判决,k=100';
convSoft.encFunc = @(x) convenc(x, poly2trellis(7,[171 133]));
convSoft.decFunc = @(y) vitdec(y, poly2trellis(7,[171 133]), 42, 'trunc', 'unquant');
convSoft.rate = 1/2;          % 码率
convSoft.delay = 42;           % 译码延迟（卷积码取6*约束长度）
convSoft.decisionType = 'soft';
convSoft.blockK = 100;
convSoft.blockN = 200;



% (648,486)LDPC码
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


 % 
encoders = [hamming,TPC_64_57,RS_255_239,BCH_63_39,convSoft,ldpc]; 
 
%% 仿真主体

EbN0dB = 0:1:10;         % 仿真的 Eb/No 范围
maxNumErrs = 1e5;        % 每个信噪比下目标错误比特数 (用于提前停止)
maxNumBits = 1e6;        % 每个信噪比下最大仿真比特数
auto = 1;

BER_results = Channel_Coding_BER_Testbench(encoders, EbN0dB, maxNumErrs, maxNumBits);

BER_Plot(auto);



