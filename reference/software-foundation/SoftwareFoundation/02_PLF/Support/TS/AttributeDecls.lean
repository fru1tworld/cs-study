-- Software Foundations in Lean, student edition (Apache-2.0).
-- Project-local imports adapted from the Penn distribution.
-- 『Software Foundations in Lean』 학생용 판(Apache-2.0). 펜실베이니아대 배포본의 import 경로를 이
-- 프로젝트에 맞게 조정했다.
module

import Lean

-- ch05_Smallstep.lean
register_label_attr SimpleArith

-- ch07_Stlc.lean
register_label_attr StlcEval
register_label_attr StlcTyping

-- ch08_StlcProp.lean
register_label_attr StlcArithEval


-- ch10_Sub.lean
register_label_attr StlcSubEval
register_label_attr StlcSubTyping

-- ch09_MoreStlc.lean
register_label_attr ExtStlcEval
register_label_attr ExtStlcTyping

-- ch13_References.lean
register_label_attr StlcRefEval
register_label_attr StlcRefTyping
