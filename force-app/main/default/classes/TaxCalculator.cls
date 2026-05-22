/* 
Generic Tax Calculator to Call Sovos Services and Return Results
Developer: Adi K
*/
public without sharing class TaxCalculator {

    public static String defaultHttpMethod = 'POST';
    public static String Header_Content_Type = 'Content‐Type';
    public static String Header_Date = 'Date';
    public static String Header_Authorization = 'Authorization';
    public static String HMAC_SHA1_ALGORITHM = 'HMACSha1';
    public static String Content_Type_JSON = 'application/json';
    public static String isoDateTimeStamp = System.Now().format('yyyy-MM-dd\'T\'HH:mm:ss.SSSXXX');
   // public static String isoDateTimeStamp = json.serialize(System.now()) ; // System.Now().format('E, dd MMM yyyy kk:mm:ss z', 'GMT');
    public static final String restPathBody = '/Twe/api/rest/';
    public static String requestSuffix = 'geoCode/single';
    public static String requestSuffixMulti = 'geoCode/multiple';
    //public static String restRoot = 'https://sstwsuat.taxware.net:7443/Twe/api/rest';
    //public static String restusrname = 'restdev1@VALPAK';
    //public static String restpswrd = 'Admin123';
    // public static String restusrname = 'VALPAK-DEV2';
    // public static String restpswrd = 'VALPAK-DEV2';
    //public static String hmacKey = 'facf3ae8-3b8e-4db6-bfc6-1bae9a858890';
    public static String hmacKey = (String) Valpak__c.getOrgDefaults().get(Valpak__c.Sovos_API_Key__c);
    public static String restRoot = (String) Valpak__c.getOrgDefaults().get(Valpak__c.Sovos_API_URL__c);
    public static String restusrname = (String) Valpak__c.getOrgDefaults().get(Valpak__c.Sovos_API_User__c);
    public static String restpswrd = (String) Valpak__c.getOrgDefaults().get(Valpak__c.Sovos_API_Pwd__c);

// Checksum (SHA256): c935dc95080e8853252aa6b3b8467c355c944ad2ad9d3b0c9d51bda8cdfea087

//-----------------------------------------------------------------------//
    // Class Constructions to do any Initializations
    // public static void TaxCalculator(){
    // }
    
/*
    // @InvocableMethod(label='Call Tax Calculator')
    // Public static List <Results> callTaxCalculator(List<id> Ids) {
    //     List<Results> responseWrapper= new List<Results>();

    //    // TaxDocRslt tdRslt = call_TaxDoc (Ids[0]);        
    //     Results res = new Results();
    //     res.taxAmt =  tdRslt.txAmt;
    //     responseWrapper.add(res);

    //     return responseWrapper;

    // }
    

 
    // Public Static void call_MultiplegeoCodes (){
    //      requestSuffix = 'geoCode/multiple';
   
    //     geoCode gc = new geoCode();
    //     geoCodes listOfGeoCodes = new geoCodes();

    //     gc.country = 'US';
    //     gc.city = 'OVERLAND PARK';
    //     gc.stateProv = 'KS';
    //     gc.pstlCd = '66204-2534';
        
    //     listOfGeoCodes.GeoCodes.add(gc);
        
    //     gc.country = 'US';
    //     gc.city = 'St Petersburg';
    //     gc.stateProv = 'KS';
    //     gc.pstlCd = '66204-2534';
        
    //     listOfGeoCodes.geoCodes.add(gc);
         
    //     String request_body = json.serialize(listOfGeoCodes.geoCodes);

    //         system.debug(request_body);
    
    //         HTTPResponse res = sendRequest(request_body);
    
    //         System.debug('Ret Status:' + res.getStatus() );
    
    //         if (res.getStatusCode() != 200) {
    //             system.debug('Tax Call Failed.' + '\n' +  res.getStatus());
    //             system.Debug(res.getBody());
    //             return ;
    //         }
    //         String jsonDataRet = res.getBody();
    
    //         System.debug('Tax Call Return Json Data' + jsonDataRet);
    //         Map<String, Object> txRetData = (Map<String, Object>) JSON.deserializeUntyped(jsonDataRet);
    //         system.debug('Geo Code:' + txRetData.get('geoCd'));
    
    //     } // MultipleGeo

    */

  Public Static string call_singlegeoCode ( string country, string city, string state, string zipcode ){
       
    requestSuffix = 'geoCode/single';  

    geoCode gc1 = New geoCode();

    gc1.country =country;
    gc1.city = city;
    gc1.stateProv = state;
    gc1.pstlCd = zipcode ;
    /*
        gc1.country = 'US';
        gc1.city = 'OVERLAND PARK';
        gc1.stateProv = 'KS';
        gc1.pstlCd = '66204-2534';
       */

    String request_body = json.serialize(gc1);
    system.debug(request_body);

    HTTPResponse res = sendRequest(request_body);

    System.debug('Ret Status:' + res.getStatus() );

    if (res.getStatusCode() != 200) {
        system.debug('Tax Call Failed.' + '\n' +  res.getStatus());
        return '' ;
        }
    String jsonDataRet = res.getBody();

    System.debug('Tax Call Return Json Data' + jsonDataRet);
    Map<String, Object> txRetData = (Map<String, Object>) JSON.deserializeUntyped(jsonDataRet);
    string strGeoCode = ('Geo Code:' + txRetData.get('geoCd'));
    system.debug(strGeoCode);

    return strGeoCode;

    }  

    Public Static TaxDocRslt call_TaxDoc (taxDOc td){  
 
        //taxDoc td = new taxDoc();
        // td.pswrd = restpswrd;
        // td.trnSrc = '01';
        // td.rsltLvl = '1';
        // td.isAudit = false;
        // td.currn = 'USD';
        // td.docDt = System.now().format('yyyy-MM-dd');
        // td.txCalcTp = 1;
        // td.trnSrc = Util.GetEnvironment();

        // taxDOclines tdl = new taxDOclines();
        TaxDocRslt tdRslt = new TaxDocRslt();

       requestSuffix = 'calcTax/doc';
   
      // td.trnDocNum = recordId;
      // td.lines = populate_taxDocLInes( recordId );

        String request_body = json.serialize(td);

        system.debug('sovos request body: ' + request_body);

        HTTPResponse res = sendRequest(request_body);

        System.debug('Ret Status:' + res.getStatus() );

        if (res.getStatusCode() != 200) {
            system.debug('Tax Call Failed.' + '\n' +  res.getStatus());
            tdRslt.taxCallErrorCode = res.getStatusCode();
            tdRslt.taxCallErrorMessage = res.getStatus();
            tdRslt.taxCallErrorMessage= res.getbody();
            return tdRslt;
        }
        String jsonDataRet = res.getBody();

        
        System.debug('Tax Call Return Json Data:' + jsonDataRet );
        Map<String, Object> txRetData = (Map<String, Object>) JSON.deserializeUntyped(jsonDataRet);
        tdRslt.trnDocNum = (String) txRetData.get('trnDocNum');
        tdRslt.txwTrnDocId = (String) txRetData.get('txwTrnDocId');
        tdRslt.txAmt = Decimal.valueOf( (String) txRetData.get('txAmt') );

        // Collect Each Line Tax Results
        tdRslt.lnRslts = new List<LnRslt>();
        
        List<Object> lnRslts = (List<Object>) txRetData.get('lnRslts');
        For ( Object lnRslt: lnRslts ) {
            LnRslt lr = new LnRslt();
            Map<String, Object> ln = (Map<String, Object>) lnRslt;
            lr.lnNm = Integer.valueOf((String) ln.get('lnNm') ) ;
            lr.lnId = (String) ln.get('lnId') ;
            lr.txwLnId =  (String) ln.get('txwLnId') ;
            lr.txAmt = Decimal.valueOf( (String) ln.get('txAmt')) ;
            lr.grossAmt = Decimal.valueOf( (String) ln.get('grossAmt') );
            lr.txRate =  Decimal.valueOf( (String) ln.get('txRate')) ;

            lr.jurRslts = New List<JurRslt>();
            List<Object> jurRslts = (List<Object>) ln.get('jurRslts');

            if (jurRslts != null ){
                For ( Object jurRslt: jurRslts ) {
                    JurRslt jlr = new JurRslt();
                    Map<String, Object> jur = (Map<String, Object>) jurRslt;
                    jlr.txJurUIDTxwTJId = (String) jur.get('txJurUIDTxwTJId') ;
                    jlr.txNameID = (String) jur.get('txNameID');
                    jlr.txName = (String) jur.get('txName');
                    jlr.txAmt = Decimal.valueOf( (String) jur.get('txAmt'));
                    jlr.txRate = Decimal.valueOf( (String) jur.get('txRate'));
                    lr.jurRslts.add(jlr);
                }   // Jurisdiction Level

            }

                tdRslt.lnRslts.add(lr);

        }       // Line Level


        // Collect Jurisdiction Level Summary Results
        tdRslt.jurSumRslts = new List<JurSumRslt>();
        List<Object> jurSumRslts = (List<Object>) txRetData.get('jurSumRslts');

        if(jurSumRslts !=  null) {        
        For ( Object jurSumRslt: jurSumRslts ) {
            JurSumRslt jsr = new JurSumRslt();
            Map<String, Object> ln = (Map<String, Object>) jurSumRslt;
            jsr.txJurUIDTxwTJId = (String) ln.get('txJurUIDTxwTJId') ;
            jsr.txJurUIDJurTp = (String) ln.get('txJurUIDJurTp') ;
            jsr.txTp = (String) ln.get('txTp') ;
            jsr.txNameID = (String) ln.get('txNameID') ;
            jsr.txName = (String) ln.get('txName') ;
            jsr.txAmt = Decimal.valueOf( (String)  ln.get('txAmt')) ;
            jsr.txableAmt = Decimal.valueOf( (String) ln.get('txableAmt')) ;
            jsr.xmptAmt = Decimal.valueOf( (String) ln.get('xmptAmt')) ;
            tdRslt.jurSumRslts.add(jsr);
        }
    }
        return tdRslt;
    }

    Public Static taxDoc Get_TaxDoc (){
        taxDoc td = new taxDoc();
        td.trnDocNum = '1234567';    
       // taxDOclines tdl = new taxDOclines();
        td.lines = populate_taxDocLInes( td.trnDocNum );
        Return td;
    }

    Public Static void call_TaxDoc (){
        requestSuffix = 'calcTax/doc';

         taxDoc td = new taxDoc();

        td.trnDocNum = '1234567';

        taxDOclines tdl = new taxDOclines();
        td.lines = populate_taxDocLInes( td.trnDocNum );

        String request_body = json.serialize(td);
        system.debug('sovos request body: ' + request_body);

        HTTPResponse res = sendRequest(request_body);

        System.debug('Ret Status:' + res.getStatus() );

        if (res.getStatusCode() != 200) {
            system.debug('Tax Call Failed.' + '\n' +  res.getStatus());
            return ;
        }
        String jsonDataRet = res.getBody();

        System.debug('Tax Call Return Json Data:' + jsonDataRet );
        Map<String, Object> txRetData = (Map<String, Object>) JSON.deserializeUntyped(jsonDataRet);
        system.debug('Tax Amount:' + txRetData.get('txAmt'));

        List<Object> lnRslts = (List<Object>) txRetData.get('lnRslts');
        For ( Object lnRslt: lnRslts ) {
            Map<String, Object> ln = (Map<String, Object>) lnRslt;
            system.debug(' lnNm:' + ln.get('lnNm') +
                        ' txAmt:' + ln.get('txAmt') +
                        ' txRate:' + ln.get('txRate')  );

            List<Object> jurRslts = (List<Object>) ln.get('jurRslts');
            For ( Object jurRslt: jurRslts ) {
                Map<String, Object> jur = (Map<String, Object>) jurRslt;
                system.debug(' txJurUIDTxwTJId:' + jur.get('txJurUIDTxwTJId') +
                        ' txNameID:' + jur.get('txNameID') +
                        ' txName:' + jur.get('txName')+
                        ' txAmt:' + jur.get('txAmt')+
                        ' txRate:' + jur.get('txRate'));
            }// Jurisdiction Level
        }       // Line Level
    }

    // public static List<taxDOclines> populate_taxDocLInes (ID recordId ){
    //     List<taxDOclines> lsTaxDOclines = new List<taxDOclines>();


    //     for ( SBQQ__QuoteLine__c  ql: [select Id, 
    //                     Name, 
    //                     SBQQ__Number__c,
    //                     SBQQ__Product__c, 
    //                     SBQQ__ProductCode__c,  SBQQ__Product__r.Name,
    //                     SBQQ__ListPrice__c, SBQQ__Quantity__c, SBQQ__NetTotal__c, 
    //                     SBQQ__StartDate__c,
    //                     SBQQ__Quote__r.SBQQ__Account__r.ZVP_External_ID__c,
    //                     SBQQ__Quote__r.SBQQ__Account__r.BillingCity, 
    //                     SBQQ__Quote__r.SBQQ__Account__r.BillingState, 
    //                     SBQQ__Quote__r.SBQQ__Account__r.BillingPostalCode, 
    //                     SBQQ__Quote__r.SBQQ__Account__r.BillingCountry, 
    //                     SBQQ__Quote__r.SBQQ__Account__r.BillingStreet 
    //                         from SBQQ__QuoteLine__c where SBQQ__Quote__c = :recordId] ){
    //         taxDOclines tdl = new taxDOclines();
    //         tdl.lnItmNum = (Integer) ql.SBQQ__Number__c;
    //         tdl.lnItmId = ql.id;
    //         tdl.grossAmt = ql.SBQQ__NetTotal__c ;
    //         tdl.qnty = 1;           //ql.SBQQ__Quantity__c;
    //         tdl.trnTp = 1;
 
    //         tdl.origTrnDt = ( (Date) ql.SBQQ__StartDate__c);
    //         tdl.goodSrvCd = '2038356';
    //         tdl.orgCd = 'VAL470';
    //         tdl.custVendCd = ql.SBQQ__Quote__r.SBQQ__Account__r.ZVP_External_ID__c; 
    //         tdl.sTCity = ql.SBQQ__Quote__r.SBQQ__Account__r.BillingCity;
    //         tdl.sTStateProv = ql.SBQQ__Quote__r.SBQQ__Account__r.BillingState;
    //         tdl.sTPstlCd = ql.SBQQ__Quote__r.SBQQ__Account__r.BillingPostalCode;
    //         tdl.sTCountry = ql.SBQQ__Quote__r.SBQQ__Account__r.BillingCountry;
          
    //         lsTaxDOclines.add(tdl);
    //     }

    //     return lsTaxDOclines;
    // }

    public static List<taxDOclines> populate_taxDocLInes (String doNum){
        List<taxDOclines> lsTaxDOclines = new List<taxDOclines>();


        for ( Integer i = 0; i < 5 ; i++ ){
            taxDOclines tdl = new taxDOclines();
            tdl.lnItmNum = i + 1;
            tdl.lnItmId = '00Q10102kSDdkdms' ; //tdl.lnItmNum.format();
            tdl.grossAmt = i * 25;
            tdl.qnty = 1;
            tdl.trnTp = 1;
            // tdl.dropShipInd = 0;
            tdl.origTrnDt =System.today();
            tdl.goodSrvCd = '2038356';
            tdl.orgCd = 'VAL470';
            tdl.custVendCd = '32110022';

            //tdl.debCredIndr = 1;
            //tdl.qntyUMCd = 'LE';
            //tdl.sTStNameNum = '3817 Millenia Blvd';
            tdl.sTCity = 'ORLANDO';
            tdl.sTStateProv = 'FL';
            tdl.sTPstlCd = '32839';
            tdl.sTCountry = 'US';

            //tdl.sFCity = 'Portland';
            //tdl.sFStateProv = 'OR';
            //tdl.sFPstlCd = '97203';
            //tdl.sFCountry = 'US';             
            // tdl.lOACity = 'Portland';
            // tdl.lOAStateProv = 'OR';
            // tdl.lOAPstlCd = '97229';
            // tdl.lOACountry = 'US';
            // tdl.lORCity = 'Portland';
            // tdl.lORStateProv = 'OR';
            // tdl.lORPstlCd = '97229';
            // tdl.lORCountry = 'US';

            lsTaxDOclines.add(tdl);
        }

        return lsTaxDOclines;
    }
//-----------------------------------------------------------------------//

   // @future (callout=true)
    public static HTTPResponse sendRequest(String request_body) {
         String jsonDataRet;
         HttpRequest req = new HttpRequest();


        req.setMethod(defaultHttpMethod);
        req.setEndpoint(restRoot + '/' + requestSuffix); // endpoint URL
        req.setHeader('Content-Type', Content_Type_JSON); // content Type
        req.setHeader('DATE',isoDateTimeStamp);

        String authorizationHeader = 'TAX ' + restusrname + ':' + getAuthorizationValue( );
        system.debug('authorizationHeader:' + authorizationHeader);
        req.setHeader('Authorization', authorizationHeader);

       // req.setHeader('CONTENT_SHA1',strSHA1);
       // req.setHeader('request_uri', restRoot + '/' + requestSuffix );

       // String strSHA1 = EncodingUtil.base64Encode (Crypto.generateDigest('SHA1', Blob.valueOf(jsonString)));
       // String strCanonical = 'application/json' + ',' + strSHA1 + ',' + request_URL + ',' + dateFormat;
       // String strSignature = EncodingUtil.base64Encode(generateHmacSHA1Signature(strCanonical, Secret_Key));
        //String authorizationHeader = system.label.APIAuth + ' ' + System.Label.Access_Id + ':' + strSignature;req.setMethod('POST');
        //req.setHeader('ACCEPT',System.label.Accept_Header); // accept headers
        //req.setHeader('Authorization', authorizationHeader);

       // req.setHeader('CONTENT_SHA1',strSHA1);
       // req.setHeader('request_uri',request_URL);
        req.setBody(request_body);
        system.debug('req:' + req);
        Http http = new Http();
        HTTPResponse res;
       // if(!test.isRunningTest()){
             res = http.send(req);
       // } // end if
        return res;
    } // end sendRequest method

    public  static  String getAuthorizationValue(){

        String hamcSignature = null;

        String hmacFinalMessage = defaultHttpMethod + Content_Type_JSON + isoDateTimeStamp + restPathBody + requestSuffix
                + restusrname + restpswrd;
        system.debug('hmacFinalMessage:' + hmacFinalMessage);
        if(Test.isRunningTest()) hmacKey = 'testKey';
        hamcSignature = EncodingUtil.base64Encode(generateHmacSHA1Signature(hmacFinalMessage, hmacKey));
        system.debug('hamcSignature:' + hamcSignature);
        return hamcSignature;

    }
    // method to generate SHA 1
    public static blob generateHmacSHA1Signature(String canonical_str, String secreteKey){
        Blob mac = Crypto.generateMac('HMacSHA1', blob.valueof(canonical_str),blob.valueof(secreteKey));
        return mac;
    }// End generateHmacSHA1Signature method
    
    public  class geoCode {
             String usrname;
             String pswrd;
        public    String city;
        public    String stateProv;
        public    String county;
        public   String pstlCd;
        public   String country;
            String oOCLmtInd;

        public geoCode(){
            usrname = restusrname;
            pswrd = restpswrd;
            oOCLmtInd = 'false';
            country = 'US';
            county = '';
        }
    } // Geo Code



     public class  discnt {
                public integer DiscountType;
                public Double DiscountAmt;
        }

    public class custAttrb{
                public string attrbType;
                public string attrbDescription;
        }

    public class taxDoc {
        public String usrname;
        public String pswrd;
        public String trnId;
        public String trnSrc;    //01
        public String rsltLvl;    //3
        public Boolean isAudit;
        public String currn;    //USD
        public date  docDt;    //2019-08-14
        public Integer txCalcTp;    //1
        public String trnDocNum;    //4910374
        public List<taxDOclines> lines;
       
        // dan
         public double  custmsDutTrfAmt;
        public  double dlvrAmt;        
        public  double dlvrInsAmt;
         public List<discnt> discnts;
        //public  boolean tdmRequired;
/*
        "usrname": "GTD Username",
        "pswrd": "GTD Password (but is not actually use for authentication in GTD Hosted - can be anything)",
        "rsltLvl": "Result Level",
        "isAudit": "Quote or Audit",
        "trnId": "Transaction ID (this is a user-supplied unique transaction identifier; cannot be used with isAudit)",
        "trnSrc": "Transaction Source",
        "tdcReqrd": "Tax Decision Codes Required",
        "tdmRequired": "Transaction Document Messages Required",
        "currn": "Currency",
        "docDt": "Document Date",
        "txCalcTp": "Calculation Type",
        "trnDocNum": "Document Number",
        "dlvrAmt": "Document Level Delivery Amount",
        "dlvrInsAmt": "Document Level Delivery Insurance Amount",
        "custmsDutTrfAmt": "Document Level Customs/Duties/Tariffs Amount",
        "discnts": {
                    "Document Level Discount Type" : "Document Level Discount Amount"
        },
        "custAttrbs": {
                    "Document Level Custom Attribute Name 1" : "Document Level Custom Attribute Value 1",
                    "Document Level Custom Attribute Name 2" : "Document Level Custom Attribute Value 2"
        },
*/

    public taxDoc(){
            usrname = restusrname;
            pswrd = restpswrd;
            trnSrc = '01';
            rsltLvl = '1';
            isAudit = false;
            currn = 'USD';
            docDt = System.Date.today();
            txCalcTp = 1;
            trnSrc = Util.GetEnvironment();
            lines = New List<taxDOclines>();

        }
    } // Tax DOc

    public  class taxDOclines {
        public Integer lnItmNum;    //1
        public String lnItmId;    //1
        public Double grossAmt;    //75.65
        public Integer qnty;    //1
        public Integer trnTp;    //1
        public Integer dropShipInd;    //0
        public Date origTrnDt;    //2019-08-14
        public String goodSrvCd;    //2038356
        public String orgCd;    //VAL470
        public String custVendCd;

        public Integer debCredIndr;    //1
        public String qntyUMCd;    //LE
        public String sTStNameNum;    //3817 Millenia Blvd
        public integer sTGeoCd;	//Ship To geoCode",
        public String sTCity;    //ORLANDO
        public String sTStateProv;    //FL
        public String sTPstlCd;    //32839
        public String sTCountry;    //US
        public integer sFGeoCd;
        public String sFCity;    //Portland
        public String sFStateProv;    //OR
        public String sFPstlCd;    //97203
        public String sFCountry;    //US
        public String lOACity;    //Portland
        public String lOAStateProv;    //OR
        public String lOAPstlCd;    //97229
        public String lOACountry;    //US
        public String lORCity;    //Portland
        public String lORStateProv;    //OR
        public String lORPstlCd;    //97229
        public String lORCountry;    //US
            // dan 
        public map<string, string> custAttrbs; // attrbType="Line Level Custom Attribute Name 1" : attrbDesc=Line Level Custom Attribute Value 1"
        public string groupCd{ get; set; }                  //Group Code
        public double origCostGood{ get; set; }     //Original Cost of Goods,
        public  string origDocNum{ get; set; }          //Original Document Number,
        public double itmWgt{ get; set; }                   //Item Weight,
        public string wgtUMCd{ get; set; }              //Unit of Measure Code - Weight,
        public string goodSrvDesc { get; set; }             //Good/Service Code Description (client SKU description),
        public date  accntDt { get; set; }                  //Accounting Date,
        public string  custVendName{ get; set; }                  //Customer/Vendor Name,
        public string custVendLocSetCd{ get; set; }             //Customer Vendor LocationSet Code
        public string thirdPartyCd{ get; set; }                 // Third Party Code,
        public string thirdPartyLocSetCd{ get; set; }       //Customer Vendor LocationSet Code
        //public string ordLocSetCd{ get; set; }                  //Organization LocationSet code
        public string orgName{ get; set; }                      //Organization Name,
        public date dlvrDt{ get; set; }                             //Delivery Date,

        //    public integer jurTp{get; set;}
        //    public long txwTJId {get; set;}
    }  

// public class billTo
//     {
//         public	integer	bTGeoCd	{ get; set; } //	 "Bill To geoCode",
//         public	string	bTLocCd	{ get; set; } //	 "Bill To Location Code",
//         public	integer	bTLocTp	{ get; set; } //	"Bill To Location Type"
//         public	string	bTCity	{ get; set; } //	 "Bill To City",
//         public	string	bTStateProv	{ get; set; } //	 "Bill To State/Province",
//         public	string	bTCounty	{ get; set; } //	 "Bill To County",
//         public	string	bTCountry	{ get; set; } //	 "Bill To Country",
//         public	string	bTPstlCd	{ get; set; } //	 "Bill To Postal Code",
//         public	string	bTPstlCdExt	{ get; set; } //	 "Bill To Postal Code Extension",
//         public	string	bTStNum	{ get; set; } //	 "Bill To Street Number",
//         public	string	bTSt	{ get; set; } //	 "Bill To Street",
//         public	string	bTStNameNum	{ get; set; } //	"Bill To Street Name with Number"
//         public	string	bTTaxID	{ get; set; } //	"Bill To Tax ID"
//         public	Boolean	bTOOCLmtInd	{ get; set; } //	"Bill To Address Out of City Limits – Indicator"
//         }

    
// public class locationOfOrderApproval{
        
//     public integer lOAGeoCd{ get; set; }    //Location of Order Approval geoCode"
//     public string lOALocCd{ get; set; }    //Location of Order Approval Location Code"
//     public integer lORLocTp{ get; set; }    //Location of Order Recording Location Type
//     public string lOACity{ get; set; }    //Location of Order Approval City"
//     public string lOAStateProv{ get; set; }    //Location of Order Approval State/Province"
//     public string lOACounty{ get; set; }    //Location of Order Approval County"
//     public string lOACountry{ get; set; }    //Location of Order Approval Country"
//     public string lOAPstlCd{ get; set; }    //Location of Order Approval Postal Code"
//     public string lOAPstlCdExt{ get; set; }    //Location of Order Approval Postal Code Extension"
//     public string lOAStNum{ get; set; }    //Location of Order Approval Street Number"
//     public string lOASt{ get; set; }    //Location of Order Approval Street"
//     public string lOAStNameNum{ get; set; }    //Location of Order Approval Street Name With Number"
//     public string lOATaxID{ get; set; } //Location of Order Approval Tax ID
//     public boolean lOAOOCLmtInd{ get; set; }    //Location of Order Approval Address Out of City Limits –    Indicator
// }

// public class locationOfOrderRecording{
//     public integer lORGeoCd{ get; set; }    //Location of Order Recording geoCode"
//     public string lORLocCd{ get; set; }    //Location of Order Recording Location Code"
//     public integer lORLocTp{ get; set; }     //Location of Order Recording Location Type
//     public string lORCity{ get; set; }    //Location of Order Recording City"
//     public string lORStateProv{ get; set; }    //Location of Order Recording State/Province"
//     public string lORCounty{ get; set; }    //Location of Order Recording County"
//     public string lORCountry{ get; set; }    //Location of Order Recording Country"
//     public string lORPstlCd{ get; set; }    //Location of Order Recording Postal Code"
//     public string lORPstlCdExt{ get; set; }    //Location of Order Recording Postal Code Extension"
//     public string lORStNum{ get; set; }    //Location of Order Recording Street Number"
//    public string lORSt{ get; set; }    //Location of Order Recording Street"
//    public string lORStNameNum{ get; set; }    //Location of Order Recording Street Name With Number"
//    public string lORTaxID{ get; set; } //Location of Order Recording Tax ID
//    public boolean lOROOCLmtInd{ get; set; }    //Location of Order Recording Address Out of City Limits –    Indicator
// }

// public class locationOfServicePerformance{
//     public string lSPGeoCd{ get; set; }	//Location of Service Performance geoCode",
//     public string lSPLocCd{ get; set; }	//Location of Service Performance Location Code",
//     public string lSPCity{ get; set; }	//Location of Service Performance City",
//     public string lSPStateProv{ get; set; }	//Location of Service Performance State/Province",
//     public string lSPCounty{ get; set; }	//Location of Service Performance County",
//     public string lSPCountry{ get; set; }	//Location of Service Performance Country",
//     public string lSPPstlCd{ get; set; }	//Location of Service Performance Postal Code",
//     public string lSPPstlCdExt{ get; set; }	//Location of Service Performance Postal Code Extension",
//     public string lSPStNum{ get; set; }	//Location of Service Performance Street Number",
//     public string lSPSt{ get; set; }	//Location of Service Performance Street",
//     public string lSPStNameNum{ get; set; }	//Location of Service Performance Street Name With Number
// }

// public class locationOfUse{
    
//     public integer  lUGeoCd { get; set; }  //Location of Use geoCode
//     public string  lULocCd { get; set; }  //Location of Use Location Code
//     public integer  lULocTp { get; set; }  // Location of Use Location Type
//     public string  lUCity { get; set; }  //Location of Use City
//     public string  lUStateProv { get; set; }  //Location of Use State/Province
//     public string  lUCounty { get; set; }  //Location of Use County
//     public string  lUCountry { get; set; }  //Location of Use Country
//     public string  lUPstlCd { get; set; }  //Location of Use Postal Code
//     public string  lUPstlCdExt { get; set; }  //Location of Use Postal Code Extension
//     public string  lUStNum { get; set; }  //Location of Use Street Number
//     public string  lUSt { get; set; }  //Location of Use Street
//     public string  lUStNameNum { get; set; }  //Location of Use Street Name With Number
//     public string  lUTaxID { get; set; }  // Location of Use Tax ID 
//     public boolean  lUOOCLmtInd { get; set; }  // Location of Use Address Out of City Limits – Indicator
// }

// public class shipFromAddress{

//     public integer sFGeoCd { get; set; }  //Ship From geoCode",
//     public string sFLocCd { get; set; }  //Ship From Location Code",
//     public integer sFLocTp { get; set; } //Ship From Location Type
//     public string sFCity { get; set; }  //Ship From City",
//     public string sFStateProv { get; set; }  //Ship From State/Province",
//     public string sFCounty { get; set; }  //Ship From County",
//     public string sFCountry { get; set; }  //Ship From Country",
//     public string sFPstlCd { get; set; }  //Ship From Postal Code",
//     public string sFPstlCdExt { get; set; }  //Ship From Postal Code Extension",
//     public string sFStNum { get; set; }  //Ship From Street Number",
//     public string sFSt { get; set; }  //Ship From Street",
//     public string sFStNameNum { get; set; }  //Ship From Street Name With Number",
//     public string sFTaxID { get; set; } //Ship From Tax ID String
//     public boolean sFOOCLmtInd { get; set; }    //Ship From Address Out of City Limits – Indicator
// }

// public class shipToAddress{
//     public string sTGeoCd{ get; set; }	//Ship To geoCode",
//     public string sTLocCd{ get; set; }	//Ship To Location Code",
//     public integer sTLocTp{ get; set; }     // Ship To Location Type
//     public string sTCity{ get; set; }	//Ship To City",
//     public string sTStateProv{ get; set; }	//Ship To State/Province",
//     public string sTCounty{ get; set; }	//Ship To County",
//     public string sTCountry{ get; set; }	//Ship To Country",
//     public string sTPstlCd{ get; set; }	//Ship To Postal Code",
//     public string sTPstlCdExt{ get; set; }	//Ship To Postal Code Extension
//     public string sTStNum{ get; set; }	//Ship To Street Number
//     public string sTSt{ get; set; }	//Ship To Street
//     public string sTStNameNum{ get; set; }	//Ship To Street Name With Number
//     public string sTTaxID{ get; set; } //Ship To Tax ID  
//     public boolean  sTOOCLmtInd { get; set; }  //Ship To Address Out of City Limits – Indicator
// }

    public class JurRslt
    {
        public Decimal txAmt { get; set; }
        public Decimal txRate { get; set; }
        public Decimal txableAmt { get; set; }
        public Decimal xmptAmt { get; set; }
        public Decimal recvrPercnt { get; set; }
        public Decimal recvrAmt { get; set; }
        public string txName { get; set; }
        public string txNameID { get; set; }
        public string txTp { get; set; }
        public string thrshldLvl { get; set; }
        public string aggrTxJurTp1 { get; set; }
        public string aggrTxJurTp2 { get; set; }
        public string txPaidToDt { get; set; }
        public string txablePaidToDt { get; set; }
        public string leasePmtTp { get; set; }
        public string txJurUIDCntry { get; set; }
        public string txJurUIDStatePrv { get; set; }
        public string txJurUIDJurTp { get; set; }
        public string txJurUIDTxwTJId { get; set; }
        public string txJurUIDStatePrvISO { get; set; }
        public string txJurUIDCntryISO { get; set; }
        public string txJurUIDCityCntyDist { get; set; }
    }

    public class MyRegNm
    {
        public string statePrv { get; set; }
        public string code { get; set; }
        public string taxable { get; set; }
        public string cntry { get; set; }
        public long  txwTJId { get; set; }
        public string status { get; set; }
        public integer jurTp { get; set; }
    }

    public class LnRslt
    {
        public Integer lnNm { get; set; }
        public string lnId { get; set; }
        public string txwLnId { get; set; }
        public Decimal txAmt { get; set; }
        public Decimal grossAmt { get; set; }
        public Decimal txRate { get; set; }
        public List<JurRslt> jurRslts { get; set; }
        public List<MyRegNm> myRegNms { get; set; }
        public string mergedResult { get; set; }
    }

    public class JurSumRslt
    {
        public Decimal txAmt { get; set; }
        public Decimal txableAmt { get; set; }
        public Decimal xmptAmt { get; set; }
        public string txName { get; set; }
        public string txNameID { get; set; }
        public string txTp { get; set; }
        public string txJurUIDCntry { get; set; }
        public string txJurUIDStatePrv { get; set; }
        public string txJurUIDJurTp { get; set; }
        public string txJurUIDTxwTJId { get; set; }
        public string txJurUIDStatePrvISO { get; set; }
        public string txJurUIDCntryISO { get; set; }
        public string thrshldLvl { get; set; }
        public string txPaidToDt { get; set; }
        public string txablePaidToDt { get; set; }
        public string leasePmtTp { get; set; }
        public string txJurUIDCityCntyDist { get; set; }
    }

    public class TaxDocRslt
    {
        public string trnDocNum { get; set; }
        public string txwTrnDocId { get; set; }
        public Decimal txAmt { get; set; }
        public List<LnRslt> lnRslts { get; set; }
        public List<JurSumRslt> jurSumRslts { get; set; }
        public Integer taxCallErrorCode { get; set; }
        public string taxCallErrorMessage { get; set; }
    }


 /*
    // public class geoCodes {
    //     list<geoCode> geoCodes = new list<geoCode>();
    // }

    // public class Results {
    //     @InvocableVariable(label='Tax Amt' description='Tax Amount for Doc' required=false)
    //     public Decimal taxAmt;
    // }

        "orgCd": "Organization Code",
        
        
        "myRegNms": [{
            "cntry": "ISO Code",
            "status": "Registration Status",
            "jurTp": "Jurisdiction Type (level)",
            "code": "Full VAT Number w/ ISO Code"
            }],
        "lnItmId": "Line Item ID",
     
        "origTrnDt": "Original Document Date",
        "grossAmt": "Gross Amount",
        "exmptAmt": "Exempt Amount",
        "txAmt": "Tax Amount",
 
        
        "debCredIndr": "Debit/Credit Indicator",
        "goodSrvCd": "Good/Service Code or a mapped SKU",
        
        "qnty": "Quantity",
        "qntyUMCd": "Unit of Measure Code - Quantity",
        "trnTp": "Transaction Type",
      
     
        "custVendCd": "Customer/Vendor Code",
        "custVendRegNms": {
            "cntry": "ISO Code",
            "status": "Registration Status",
            "jurTp": "Jurisdiction Type (level)",
            "code": "Full VAT Number w/ ISO Code"
            },
        "myEntUseCd": "User-mapped Entity/Use Code",
        "thirdPartyName": "Third Party Name",
        
        "thirdPrtyRegNms": {
            "cntry": "ISO Code",
            "status": "Registration Status",
            "jurTp": "Jurisdiction Type (level)",
            "code": "Full VAT Number w/ ISO Code"
            },
        "dlvrAmt": "Line Level Delivery Amount",
        
        "dlvrInsAmt": "Line Level Delivery Insurance Amount",
        "myDlvrTermsCode": "Delivery Terms Code", 
        "myMTCd": "Mode of Transport Code",
        "dropShipInd": "Drop Ship Indicator",
        "custmsDutTrfAmt": "Line Level Customs/Duties/Tariffs Amount",
         
        "pmtDueDt": "Payment Due Date",
        "pmtRcvedDt": "Payment Received Date",
        "receiptDt": "Receipt Date",
        "srvcPerfDt": "Service Performance Date",
        "taxIdNum": "Tax ID Number",
        "titleTrnsDt": "Title Transfer Date?",
        "contractStartDt": "Contract Start Date",
        "contractEndDt": "Contract End Date",
        "posInd": "Point of Sale Indicator",
        "restockFee": "Restock Fee",   
        "returnOfGoodsDt": "Return of Goods Date",
        "cntryOfOrigin": "Country of Origin",
        "natureOfTrn": "Nature of Transaction",
        "portLoadUnload": "Port of Loading/Unloading",
        "regOrignDestCd": "Original Destination Code",
        "imptDt": "Import Date",

        "leasingInf": {
            "cntrctAmt": "Contract Amount",
            "buyOutAmt": "Buy Out Amount",
            "fairMktVlAmt": "Fair Market Value Amount",
            "eqpmntCost": "Equipment Cost",
            "cntrctId": "Contract ID"
        },
*/

}