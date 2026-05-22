/**
 * Created by akantipu on 11/15/2019.
 */

({
    onTableImport: function (cmp, evt, helper) {
        helper.disableExcelInput(cmp);
        helper.importTableAndThrowEvent(cmp, evt, helper);
    }
})