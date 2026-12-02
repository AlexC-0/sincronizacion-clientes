String suffix=String.valueOf(System.now().getTime());
List<Account> accounts=new List<Account>{
    new Account(Name='SC Ficticio normal '+suffix,Phone='+34 900 000 101'),
    new Account(Name='SC Ficticio respuesta perdida '+suffix,Phone='+34 900 000 102'),
    new Account(Name='SC Ficticio sin llegada '+suffix,Phone='+34 900 000 103')
};
insert accounts;
System.debug(LoggingLevel.INFO,'SC_DEMO_CUENTAS='+JSON.serialize(new Map<String,Object>{
    'normal'=>accounts[0].Id,'perdida'=>accounts[1].Id,'sinLlegada'=>accounts[2].Id
}));
