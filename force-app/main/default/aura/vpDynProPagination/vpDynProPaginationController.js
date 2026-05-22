({
    myAction:  function(cmp, event, helper){
        var size = cmp.get("v.listSize");
        var dSize = cmp.get("v.dispSize");
        var page = Math.ceil(size/dSize);
        console.log("listSize: "+size+ " max page: "+ page);
        cmp.set("v.currentPageNumber", 1);
        cmp.set("v.maxPageNumber", page);
    },
    firstPage : function(cmp, event, helper) {
        var size = cmp.get("v.listSize");
        var dSize = cmp.get("v.dispSize");
        var page = Math.ceil(size/dSize);
        cmp.set("v.maxPageNumber", page);

        cmp.set("v.currentPageNumber", 1);
        helper.fireEvent(cmp,event);
    },
    nextPage : function(cmp, event, helper) {
        cmp.set("v.currentPageNumber",Math.min(cmp.get("v.currentPageNumber")+1,cmp.get("v.maxPageNumber")));
        helper.fireEvent(cmp,event);
    },
    prevPage : function(cmp, event, helper) {
        cmp.set("v.currentPageNumber", Math.max(cmp.get("v.currentPageNumber")-1, 1));
        helper.fireEvent(cmp,event);
    },
    lastPage : function(cmp, event, helper) {
        //console.debug("size:  "+size+"  dSize:  "+dSize+" page:  "+ page);
        cmp.set("v.currentPageNumber", cmp.get("v.maxPageNumber"));
        helper.fireEvent(cmp,event);
    }

})