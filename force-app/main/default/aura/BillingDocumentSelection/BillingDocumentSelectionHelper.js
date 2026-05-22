/**
 * Created by pmelech on 6/27/2019.
 */
({
    setUrl : function (component, event) {
        var url = null;
        var accountId = component.get('v.recordId');
        var documentRange = component.get('v.documentRange');
        var statementType = component.get('v.statementType');
        
        
      //  var documentRange = event.getSource().get("v.label").split(' ')[0];
        console.log('docRange: ' + documentRange);
        console.log('statementType: ' + statementType);

        if(documentRange != null) {
            if (statementType ==  'Client Summary') {
            //    if (documentRange != '1' && documentRange != 'all') {
            //        var url = '/apex/StatementsDunningDocument?actionType=Statement+' + documentRange + '+Day+Print&renderType=pdf&statementType=ClientSummary&Id=' + accountId;
            //    } else if(documentRange == '1' ) {
            //        var url = '/apex/StatementsDunningDocument?actionType=Statement+1+Year+Print&renderType=pdf&statementType=ClientSummary&Id=' + accountId;
            //    } else if(documentRange == 'all' ) {
                    var url = '/apex/StatementsDunningDocument?actionType=Statement+All+Activity+Print&renderType=pdf&statementType=ClientSummary&Id=' + accountId;
            //    }
            } else if (statementType ==  'Client Detailed') {
                if (documentRange != '1' && documentRange != 'all') {
                    var url = '/apex/StatementsDetailedDocument?actionType=Statement+' + documentRange + '+Day+Print&renderType=pdf&statementType=ClientDetailed&Id=' + accountId;
                } else if(documentRange == '1' ) {
                    var url = '/apex/StatementsDetailedDocument?actionType=Statement+1+Year+Print&renderType=pdf&statementType=ClientDetailed&Id=' + accountId;
                } else if(documentRange == 'all' ) {
                    var url = '/apex/StatementsDetailedDocument?actionType=Statement+All+Activity+Print&renderType=pdf&statementType=ClientDetailed&Id=' + accountId;
                }  
            } else { //internal
                if (documentRange != '1' && documentRange != 'all') {
                    var url = '/apex/StatementsInternalDocument?actionType=Statement+' + documentRange + '+Day+Print&renderType=pdf&statementType=internal&Id=' + accountId;
                } else if(documentRange == '1' ) {
                    var url = '/apex/StatementsInternalDocument?actionType=Statement+1+Year+Print&renderType=pdf&statementType=internal&Id=' + accountId;
                } else if(documentRange == 'all' ) {
                    var url = '/apex/StatementsInternalDocument?actionType=Statement+All+Activity+Print&renderType=pdf&statementType=internal&Id=' + accountId;
                }
            }
        }

        component.set('v.url', url);
    }

})