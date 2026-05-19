function decBits_rs = func_CCSDS_RS_decoder(rxBits_rs,m_rs,k_rs)

    % 将接收比特转换回符号（用于译码）
    rxSymbols_rs = bi2de(reshape(rxBits_rs, m_rs, [])', 'left-msb');
    
    % RS译码
    [decSymbols_rs, ~] = ccsdsRSDecode(rxSymbols_rs, k_rs);

    % 将译码符号转回比特
    decBits_rs = reshape(de2bi(decSymbols_rs, m_rs, 'left-msb')', [], 1);

end