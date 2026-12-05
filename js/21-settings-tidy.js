// 21-settings-tidy.js — group settings into entry buttons, each opening its own sub-screen
(function(){
  "use strict";
  var $=function(id){return document.getElementById(id);};
  function init(){
    var entries=$("set-entries"), back=$("set-back");
    if(!entries||!back) return false;
    var groups=[].slice.call(document.querySelectorAll(".set-group"));
    var lastGroup=null;
    function showEntries(refocus){
      groups.forEach(function(g){g.hidden=true;});
      back.hidden=true;
      entries.hidden=false;
      if(refocus&&lastGroup){
        var b=entries.querySelector('[data-setg="'+lastGroup+'"]');
        if(b){b.focus();return;}
      }
      var t=$("set-title"); if(t){t.setAttribute("tabindex","-1");}
    }
    function showGroup(id){
      lastGroup=id;
      entries.hidden=true;
      groups.forEach(function(g){g.hidden=(g.id!==id);});
      back.hidden=false;
      var h=$(id+"-h");
      if(h){h.setAttribute("tabindex","-1");h.focus();}
      if(id==="setg-privacy" && typeof renderBlockedList==="function"){ try{ renderBlockedList(); }catch(e){} }
    }
    entries.addEventListener("click",function(e){
      var b=e.target.closest(".set-entry"); if(!b) return;
      showGroup(b.getAttribute("data-setg"));
    });
    back.addEventListener("click",function(){ showEntries(true); });
    var oldShow=window.showView;
    if(typeof oldShow==="function" && !oldShow.__setTidyWrapped){
      var wrapped=function(name){
        oldShow(name);
        if(name==="settings"){ lastGroup=null; showEntries(false); }
      };
      wrapped.__setTidyWrapped=true;
      window.showView=wrapped;
    }
    return true;
  }
  var tries=0;
  var iv=setInterval(function(){
    tries++;
    if(init()||tries>40) clearInterval(iv);
  },250);
})();
