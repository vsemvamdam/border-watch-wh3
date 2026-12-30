"""Pack a local development copy or build a release. No game files are included."""
from pathlib import Path
import struct, uuid, sys
import xml.etree.ElementTree as E
here=Path(__file__).resolve().parent

def pack(path, files):
    index=bytearray()
    data=bytearray()
    for key, body in sorted(files.items()):
        index += struct.pack('<IB',len(body),0)+key.replace('/','\\').encode()+b'\0'
        data += body
    path.write_bytes(struct.pack('<4s6I',b'PFH5',3,0,0,len(files),len(index),0)+index+data)

def layout(key,x,icon):
    def uid(s):
        a=uuid.uuid5(uuid.NAMESPACE_URL,'borderwatch/v1/'+key+'/'+s).hex.upper()
        return '-'.join((a[:8],a[8:12],a[12:16],a[16:20],a[20:]))
    def add(parent,tag,code,**attrs):
        return E.SubElement(parent,tag,this=uid(code),uniqueguid=uid(code),**attrs)
    doc=E.Element('layout',version='142',comment='',precache_condition='')
    tree=E.SubElement(E.SubElement(doc,'hierarchy'),'root',this=uid('root'))
    t=E.SubElement(tree,key,this=uid(key))
    E.SubElement(t,'bw_label',this=uid('label'))
    elements=E.SubElement(doc,'components')
    root=add(elements,'root','root',id='root',currentstate=uid('canvas'),defaultstate=uid('canvas'))
    add(E.SubElement(root,'states'),'newstate','canvas',name='NewState',width='1600',height='900',interactive='true')
    btn=add(elements,key,key,id=key,offset=f'{x}.00,215.00',currentstate=uid('active'),defaultstate=uid('active'),
            tooltipslocalised='true',soundcategory='UI_GBL_TMP_Square_Large_Text_Button')
    commands=E.SubElement(btn,'callbackwithcontextlist')
    E.SubElement(commands,'callback_with_context',callback_id='Button')
    E.SubElement(commands,'callback_with_context',callback_id='ScriptEventReporter')
    E.SubElement(commands,'callback_with_context',callback_id='ContextCommandRightClick',
                 context_object_id='CcoStaticObject',context_function_id=f'TriggerScriptEvent("bw_previous_{key}")')
    images=E.SubElement(btn,'componentimages')
    skins={'under':'square_medium_text_underlay','active':'square_medium_text_active','hover':'square_medium_text_hover','down':'square_medium_text_pressed','icon':icon}
    for name,filename in skins.items():
        add(images,'component_image','img'+name,imagepath='ui/skins/default/'+filename+'.png')
    states=E.SubElement(btn,'states')
    for name in ('active','hover','down'):
        state=add(states,name,name,name=name,width='143',height='34',interactive='true')
        metrics=E.SubElement(state,'imagemetrics')
        for layer in ('under',name):
            add(metrics,'image',name+layer,componentimage=uid('img'+layer),width='143',height='34',tile='true',margin='0.00,26.00,0.00,26.00')
        add(metrics,'image',name+'icon',componentimage=uid('imgicon'),width='22',height='22',offset='10.00,6.00')
    label=add(elements,'bw_label','label',id='bw_label',offset='29.00,0.00',currentstate=uid('cap'),defaultstate=uid('cap'))
    cap=add(E.SubElement(label,'states'),'default','cap',name='default',width='105',height='34',interactive='false')
    E.SubElement(cap,'component_text',textvalign='Center',texthalign='Center',texthbehaviour='Never split',
                 textlocalised='true',font_m_font_name='brand_header',font_m_size='12',font_m_colour='#FFF8D7FF',font_m_leading='2',fontcat_name='header_12')
    E.indent(doc)
    return b'<?xml version="1.0"?>\n'+E.tostring(doc,encoding='utf-8')

def build(target):
    target.mkdir(exist_ok=True,parents=True)
    files={'script/campaign/mod/bw_border_watch.lua':(here/'bw_border_watch.lua').read_bytes()}
    for key,x,icon in [('bw_home',0,'icon_at_war'),('bw_edge',143,'icon_marker_small_spy')]:
        files['ui/border_watch/'+key+'.twui.xml']=layout(key,x,icon)
    pack(target/'border_watch.pack',files)
if __name__=='__main__':
    build(Path(sys.argv[1]) if len(sys.argv)>1 else here)
