// Explicit synthetic storage fixture, never evidence of earned currency or travel.
::OldExchangeBridgeStorage <- {Original=null};
::AgentBridge.register("audit.account_pressure",function(args){
    local O=::OldExchangeRuntime,c=O.Store.capture(),s=c.State,C=O.Core;
    ::OldExchangeBridgeStorage.Original=c.Raw;
    // Use actual town identities while maximizing the saved owned envelope.
    local towns=::World.EntityManager.getSettlements(),anchor=towns[0].getID(),target=towns[1].getID();
    if(!s.IntroPaid && !C.intro(s,10,true))throw "Storage fixture initialization";
    for(local i=0;s.Visit<8 && i<8;i++){
        local day=s.Visit==0 ? 13:s.NextVisit;
        if(!C.open(s,day,anchor,"Storage fixture",0,target,"Storage destination"))throw "Storage fixture visit";
    }
    O.Catalogue.refit(s);
    local details="",place="",reason="",name="";
    for(local i=0;i<2048;i++)details+="d";
    for(local i=0;i<160;i++){place+="p";reason+="r";}
    for(local i=0;i<100;i++)name+="W";
    s.ReportCount=4;
    for(local i=0;i<4;i++)foreach(key,value in {Visit=7-i,Target=100+i,Kind="survey",Category="",Name=name,Day=13+i,Place=place})s["P"+i+"_"+key]=value;
    for(local i=0;i<3;i++){s["O"+i+"_Details"]=details;s["O"+i+"_Name"]=name;}
    s.ReceiptCount=8;
    for(local i=0;i<8;i++){s["R"+i+"_Reason"]=reason;s["R"+i+"_Amount"]=2;s["R"+i+"_Day"]=13+i;}
    s.AnchorName=name;s.DispatchName=name;s.JobTownName=name;s.Notice="";s.JobPlace="";
    for(local i=0;i<512;i++){s.Notice+="n";s.JobPlace+="j";}
    local encoded=O.Store.encode(s);
    if(encoded.len()>=O.Store.MaximumBytes || !O.Store.save(c,s))throw "Native maximum storage admission";
    return {SyntheticStorageOnly=true,Bytes=encoded.len(),Maximum=O.Store.MaximumBytes,Receipts=s.ReceiptCount,Reports=s.ReportCount,Raw=encoded};
});
::AgentBridge.register("audit.account_restore_fixture",function(args){
    local raw=::OldExchangeBridgeStorage.Original;if(raw==null)throw "No original storage fixture witness";
    local O=::OldExchangeRuntime,c=O.Store.capture(),original=O.Store.decode(raw);
    return {Restored=O.Store.save(c,original),Raw=O.Store.capture().Raw};
});
