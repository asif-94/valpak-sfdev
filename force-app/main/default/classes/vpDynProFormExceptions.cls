public with sharing class vpDynProFormExceptions {
    public static vpDynProGridData fillExceptions( vpDynProGridData retData) {
        // Fill any Exption Data, Grid Cols  here ///
           // Convert ZVP_Graphic_Links__c to URL type column
        for (vpDynProGridCols col : retData.lstGCols) {
            if (col.fieldName == 'ZVP_Graphic_Links__c') {

                col.type = 'url';        
                col.editable = false;
                if (col.typeAttributes == null) {
                    col.typeAttributes = new vpDynProGridCols.tA();
                }

                vpDynProGridCols.lA labelObj = new vpDynProGridCols.lA();
                labelObj.fieldName = 'ZVP_Graphic_Links__c';
                col.typeAttributes.label = (Object) labelObj;
                col.typeAttributes.name = 'openUrl';
              //  col.typeAttributes.variant = 'base';
            }
        }
        
       // After all the Eceptions return back the results to Screen
        return retData;
    }

       
     
}