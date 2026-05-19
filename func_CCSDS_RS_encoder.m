function codeBits_rs = func_CCSDS_RS_encoder(msgBits_rs,m_rs,k_rs)

    % 将比特转换为符号（0~255的整数）
    msgSymbols_rs = bi2de(reshape(msgBits_rs, m_rs, [])', 'left-msb');
    
    % RS编码（输出为整数符号）
    % ccsdsRSEncode 默认生成 (255,239) CCSDS RS码，可通过参数调整
    codeSymbols_rs = ccsdsRSEncode(msgSymbols_rs,k_rs);
    
    % 将编码符号转回比特串（用于调制或计算误比特率）
    codeBits_rs = reshape(de2bi(codeSymbols_rs, m_rs, 'left-msb')', [], 1);

end