@IsTest
public class vpDynProFormExceptions_Test {

    @IsTest
    static void testFillExceptions() {

      // dummy column wrapper
        vpDynProGridCols col = new vpDynProGridCols();
        col.fieldName = 'ZVP_Graphic_Links__c';
        col.type = 'text';
        col.editable = true;
        col.typeAttributes = null; // to test null handling

       //  retData wrapper with this column
        vpDynProGridData data = new vpDynProGridData();
        data.lstGCols = new List<vpDynProGridCols>{ col };

        vpDynProGridData result = vpDynProFormExceptions.fillExceptions(data);


        vpDynProGridCols updatedCol = result.lstGCols[0];

        System.assertEquals('url', updatedCol.type, 'Type should be url');
        System.assertEquals(false, updatedCol.editable, 'Editable should be false');
        System.assertNotEquals(null, updatedCol.typeAttributes, 'typeAttributes should be created');

        // label object
        vpDynProGridCols.lA lbl = (vpDynProGridCols.lA) updatedCol.typeAttributes.label;
        System.assertEquals(
            'ZVP_Graphic_Links__c',
            lbl.fieldName,
            'Label fieldName should match'
        );

        // name attribute
        System.assertEquals(
            'openUrl',
            updatedCol.typeAttributes.name,
            'name typeAttribute should be openUrl'
        );
    }
}