({
	getpaginationList : function(component, pageNum) {
		var paginationList = [];
    	var OrderDistList = component.get("v.OrderDistList");
    	var pageSize = component.get("v.pageSize");
     	var totalPages = component.get("v.totalPages");
    	var totalRecords = component.get("v.totalRecords");
    
        var startIndex = (pageNum - 1) * pageSize;
        var endIndex = Math.min(startIndex + pageSize - 1, totalRecords - 1);
        for(var i=startIndex; i<=endIndex ; i++)
        {
          paginationList.push(OrderDistList[i]);
        }
            component.set('v.paginationList', paginationList);

        component.set("v.currentPage",pageNum);
	}
	
})