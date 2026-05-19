function decBits = func_BCH_decoder(rxBits,n,k)

    decBits = double(bchdec(gf(rxBits),n,k).x);

end