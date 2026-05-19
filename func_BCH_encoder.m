function codeBits = func_BCH_encoder(msgBits,n,k)

    codeBits = double(bchenc(gf(msgBits),n,k).x);

%     msgSymbols = gf(reshape(msgBits, 1, k));
%     
%     codeSymbols = bchenc(msgSymbols,n,k);
% 
%     codeBits = codeSymbols.x;

end
