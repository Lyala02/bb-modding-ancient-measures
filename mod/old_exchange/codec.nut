// Canonical UTF-8 byte framing. Only bounded, detached data crosses this boundary.
::OldExchangeRuntime.Codec <- {
    Maximum=32768,
    function utf8(text) {
        for(local i=0;i<text.len();i++) {
            local c=text[i]&255;if(c==0)return false;if(c<128)continue;
            local count=c>=194 && c<=223 ? 1:c>=224 && c<=239 ? 2:c>=240 && c<=244 ? 3:-1;
            if(count<0 || i+count>=text.len())return false;
            local first=text[i+1]&255;
            if((c==224 && first<160) || (c==237 && first>=160) || (c==240 && first<144) || (c==244 && first>=144))return false;
            for(local n=0;n<count;n++){i++;local next=text[i]&255;if(next<128 || next>191)return false;}
        }
        return true;
    },
    function pack(value,depth=0) {
        if(depth>8)throw "Data nesting limit";
        local t=typeof value,body="",tag="";
        switch(t) {
            case "null":tag="n";break;
            case "bool":tag="b";body=value ? "1":"0";break;
            case "integer":tag="i";body=value.tostring();break;
            case "float":
                if(value!=value || value>1000000000 || value< -1000000000)throw "Invalid number";
                tag="f";body=format("%.9g",value);break;
            case "string":if(!this.utf8(value))throw "Expected UTF-8 text without NUL";tag="s";body=value;break;
            case "array":
                tag="a";if(value.len()>256)throw "Array limit";
                foreach(v in value)body+=this.pack(v,depth+1);break;
            case "table":
                tag="t";local keys=[];if(value.len()>256)throw "Table limit";
                foreach(k,v in value){if(typeof k!="string")throw "String keys required";keys.push(k);}keys.sort();
                foreach(k in keys)body+=this.pack(k,depth+1)+this.pack(value[k],depth+1);break;
            default:throw "Only plain data is supported";
        }
        if(body.len()>this.Maximum)throw "Data envelope limit";
        return tag+body.len()+":"+body;
    },
    function read(raw,cursor,depth=0) {
        if(depth>8 || cursor.At>=raw.len())throw "Truncated data";
        local tag=raw.slice(cursor.At,cursor.At+1);cursor.At++;
        local end=raw.find(":",cursor.At);if(end==null || end==cursor.At || end-cursor.At>5)throw "Invalid data length";
        local digits=raw.slice(cursor.At,end);foreach(c in digits)if(c<48 || c>57)throw "Invalid data length";
        local n=digits.tointeger();if(n.tostring()!=digits || n>this.Maximum)throw "Noncanonical data length";
        cursor.At=end+1;end=cursor.At+n;if(end>raw.len())throw "Truncated data body";
        local body=raw.slice(cursor.At,end),value=null;
        if(tag=="a" || tag=="t") {
            local part={At=0};value=tag=="a" ? []:{};
            while(part.At<body.len()) {
                if(value.len()>=256)throw "Container limit";
                local v=this.read(body,part,depth+1);
                if(tag=="a")value.push(v);
                else {if(typeof v!="string" || v in value)throw "Invalid data key";value[v] <- this.read(body,part,depth+1);}
            }
        } else switch(tag) {
            case "n":if(n!=0)throw "Invalid null";break;
            case "s":value=body;break;
            case "b":if(body!="0" && body!="1")throw "Invalid bool";value=body=="1";break;
            case "i":
                if(body.len()==0 || body.len()>11)throw "Invalid integer";
                foreach(i,c in body)if((c<48 || c>57) && !(i==0 && c==45))throw "Invalid integer";
                value=body.tointeger();if(value.tostring()!=body)throw "Noncanonical integer";break;
            case "f":
                if(body.len()==0 || body.len()>20)throw "Invalid float";
                foreach(c in body)if((c<48 || c>57) && [45,43,46,101].find(c)==null)throw "Invalid float";
                value=body.tofloat();if(value!=value || format("%.9g",value)!=body)throw "Noncanonical float";break;
            default:throw "Unknown data tag";
        }
        cursor.At=end;return value;
    },
    function unpack(raw) {
        if(typeof raw!="string" || raw.len()>this.Maximum)throw "Data envelope limit";
        local c={At=0},value=this.read(raw,c);
        if(c.At!=raw.len() || this.pack(value)!=raw)throw "Noncanonical data";
        return value;
    },
    function copy(value){return this.unpack(this.pack(value));}
};
